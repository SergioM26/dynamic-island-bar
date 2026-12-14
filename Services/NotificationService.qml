pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import "../Config"

// The desktop's notification daemon, shown in the island, plus windows that
// ask for attention. One notice shows at a time on the focused monitor:
// notifications in arrival order, then the oldest window asking for attention.
// See docs/DESIGN.md, "Notifications".
Singleton {
    id: root

    // Notifications waiting to be shown, oldest first.
    property var queue: []
    // Windows that asked for attention, by address ("0x…"), oldest first.
    property var attention: []
    // Do not disturb: notifications are held back (only critical ones show).
    property alias dnd: persist.dnd
    property int missed: 0
    // The monitor that was focused when the notice arrived.
    property string preferredMonitorName: ""
    // Where the notice shows: the preferred monitor, else another one, but
    // never over a fullscreen window (a presentation, a video, a game);
    // with every monitor fullscreen it waits. Critical ones show anyway.
    readonly property string hostMonitorName: {
        const monitors = Hyprland.monitors.values
        const free = monitors.filter(monitor => !(monitor.activeWorkspace?.hasFullscreen ?? false))
            .map(monitor => monitor.name)
        if (free.includes(preferredMonitorName))
            return preferredMonitorName
        if (free.length > 0)
            return free[0]
        return current?.urgency === NotificationUrgency.Critical ? preferredMonitorName : ""
    }
    // Set by the host island while the notice is on screen, and while the
    // pointer is over it; the timeout only runs while shown and not hovered.
    property bool displayed: false
    property bool hovered: false

    readonly property var current: queue.length > 0 ? queue[0] : null
    // Notifications from the same app show together as one notice (a chat
    // catching up after a while sends a burst): the whole group, oldest
    // first, and its newest, whose content the notice shows.
    readonly property var currentGroup: current === null ? []
        : queue.filter(item => groupKey(item) === groupKey(current))
    readonly property var latest: currentGroup.length > 0
        ? currentGroup[currentGroup.length - 1] : null

    // Critical ones never merge: each needs its own answer.
    function groupKey(notification): string {
        if (notification.urgency === NotificationUrgency.Critical)
            return "critical:" + notification.id
        return appNameOf(notification)
    }
    // The window shown for attention: { address, appName, workspace }. Its
    // details follow Hyprland, which fills them in a moment after the event.
    readonly property var currentAttention: current === null && attention.length > 0
        && !dnd ? describeWindow(attention[0]) : null

    function describeWindow(address: string): var {
        const window = Hyprland.toplevels.values.find(
            toplevel => "0x" + toplevel.address === address)
        const windowClass = window?.lastIpcObject?.class ?? ""
        return {
            address: address,
            appName: windowClass.length > 0 ? root.appLabel(windowClass)
                : (window?.title || "A window"),
            appClass: windowClass,
            workspace: window?.workspace?.id ?? -1
        }
    }
    // "notification", "attention" or "".
    readonly property string kind: current !== null ? "notification"
        : currentAttention !== null ? "attention" : ""

    PersistentProperties {
        id: persist
        reloadableId: "dibarNotifications"
        property bool dnd: false
    }

    function setDnd(enabled: bool): void {
        root.dnd = enabled
        if (!enabled)
            root.missed = 0
    }

    function showOn(): void {
        root.preferredMonitorName = Hyprland.focusedMonitor?.name ?? ""
    }

    // The app's name: as sent, else from its desktop entry (browsers often
    // send none).
    function appNameOf(notification): string {
        if (!notification)
            return ""
        if (notification.appName.length > 0)
            return notification.appName
        const entry = notification.desktopEntry.length > 0
            ? DesktopEntries.byId(notification.desktopEntry)
                ?? DesktopEntries.heuristicLookup(notification.desktopEntry)
            : null
        return entry?.name ?? "Notification"
    }

    function displayTime(notification): int {
        if (notification.urgency === NotificationUrgency.Critical)
            return 0
        const requested = notification.expireTimeout
        return requested > 0 ? Math.max(3000, Math.min(10000, requested)) : 5000
    }

    // Leaves the queue without touching the notification itself.
    function drop(notification): void {
        root.queue = root.queue.filter(item => item !== notification)
    }

    // Click: the newest one's default action, else its app's window; the
    // group goes with it.
    function open(): void {
        const notification = root.latest
        if (!notification)
            return

        const action = Array.from(notification.actions).find(item => item.identifier === "default")
        if (action)
            action.invoke()
        else
            root.focusApp(notification.desktopEntry || notification.appName)
        root.closeGroup(item => item.dismiss())
    }

    function dismiss(): void {
        root.closeGroup(item => item.dismiss())
    }

    // Takes the shown group out of the queue, then dismisses or expires it.
    function closeGroup(close): void {
        const group = root.currentGroup
        root.queue = root.queue.filter(item => !group.includes(item))
        for (const item of group)
            close(item)
    }

    function focusApp(name: string): void {
        const wanted = name.toLowerCase()
        if (wanted.length === 0)
            return
        const window = Hyprland.toplevels.values.find(toplevel => {
            const windowClass = (toplevel.lastIpcObject?.class ?? "").toLowerCase()
            return windowClass.length > 0
                && (windowClass.includes(wanted) || wanted.includes(windowClass))
        })
        if (window)
            root.focusWindow("0x" + window.address)
    }

    function focusWindow(address: string): void {
        Hyprland.dispatch(WorkspaceService.luaConfig
            ? `hl.dsp.focus({ window = "address:${address}" })`
            : `focuswindow address:${address}`)
    }

    // Go: the window that asked for attention.
    function goToAttention(): void {
        const item = root.currentAttention
        if (!item)
            return
        root.focusWindow(item.address)
        root.forgetAttention(item.address)
    }

    function dismissAttention(): void {
        if (root.currentAttention)
            root.forgetAttention(root.currentAttention.address)
    }

    function forgetAttention(address: string): void {
        root.attention = root.attention.filter(item => item !== address)
    }

    // Only registered when enabled, so another daemon can be used instead.
    LazyLoader {
        active: Settings.enableNotifications

        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: false
            imageSupported: true
            actionsSupported: true
            persistenceSupported: true

            onNotification: notification => {
                notification.tracked = true
                if (root.dnd && notification.urgency !== NotificationUrgency.Critical) {
                    root.missed += 1
                    // Held back, not kept: the history is a later step.
                    notification.expire()
                    return
                }

                notification.closed.connect(() => root.drop(notification))
                if (root.queue.length === 0)
                    root.showOn()
                root.queue = [...root.queue, notification]
            }
        }
    }

    // Each notification shows for its time, paused while hovered or hidden
    // behind another view; critical ones stay until clicked or dismissed.
    Timer {
        id: expireTimer
        running: root.current !== null && root.displayed && !root.hovered
            && root.displayTime(root.current) > 0
        interval: root.current ? Math.max(1000, root.displayTime(root.current)) : 5000
        // The group's time starts with its first; later ones join it
        // without extending it, so a busy chat can't hold the island open.
        onTriggered: root.closeGroup(item => item.expire())
    }

    onCurrentChanged: if (current !== null) showOn()

    // Urgent windows: Hyprland marks a window urgent when it asks for
    // attention (a sign-in page opened by another app, for example) instead
    // of taking focus. Focusing it, or closing it, clears it.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            const address = "0x" + event.data.split(",")[0].replace(/^0x/, "")
            switch (event.name) {
            case "urgent":
                if (root.attention.includes(address))
                    return
                Hyprland.refreshToplevels()
                if (root.attention.length === 0 && root.current === null)
                    root.showOn()
                root.attention = [...root.attention, address]
                break
            case "activewindowv2":
            case "closewindow":
                root.forgetAttention(address)
                break
            }
        }
    }

    // "app.zen_browser.zen" → "Zen Browser"; "firefox" → "Firefox".
    function appLabel(windowClass: string): string {
        const entry = DesktopEntries.byId(windowClass)
            ?? DesktopEntries.heuristicLookup(windowClass)
        if (entry?.name)
            return entry.name
        const last = windowClass.split(".").pop().replace(/[-_]/g, " ")
        return last.length > 0 ? last[0].toUpperCase() + last.slice(1) : "A window"
    }

    IpcHandler {
        target: "notifications"

        function toggleDnd(): void { root.setDnd(!root.dnd) }
        function enableDnd(): void { root.setDnd(true) }
        function disableDnd(): void { root.setDnd(false) }
        function isDnd(): bool { return root.dnd }
        function dismiss(): void {
            if (root.kind === "notification") root.dismiss()
            else root.dismissAttention()
        }
        function clear(): void {
            for (const notification of root.queue)
                notification.dismiss()
            root.queue = []
            root.attention = []
        }
    }
}
