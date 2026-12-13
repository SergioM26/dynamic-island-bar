pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../Config"

// Screenshots over a frozen screen. Every monitor is captured before anything
// changes on screen, so menus and hover states stay as they were; the island
// then offers Region, Window, and Screen over that still image, and the shot
// is cut from it. See docs/DESIGN.md, "Screenshots".
Singleton {
    id: root

    readonly property var modes: ["region", "window", "screen"]

    // Set from the request until the overlay is gone. The island takes the
    // overlay layer from here on, before it is mapped over fullscreen windows.
    property bool active: false
    // The overlay is open: the frozen screens and the mode strip are shown.
    property bool visible: false
    // A region is being dragged; the island steps aside.
    property bool selecting: false
    // The shot is taken: the island shows it for a moment, then closes.
    property bool done: false
    property string mode: "region"
    property string hostMonitorName: ""
    // Screen name → frozen image file.
    property var frozen: ({})
    // Monitor name → { x, y, scale }, in Hyprland's logical layout.
    property var monitors: ({})
    // Visible windows, topmost first, in global logical coordinates.
    property var windows: []
    property string lastFile: ""

    // The frozen images are written uncompressed (grim -l 0): about 60 ms
    // for two screens instead of a second, in the runtime directory (memory).
    readonly property string frozenDirectory:
        (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/dibar-screenshot"
    readonly property string saveDirectory: {
        const path = Settings.screenshotDirectory
        return path.startsWith("~/") ? Quickshell.env("HOME") + path.slice(1) : path
    }

    // Enter in the island: capture the window or screen under the pointer.
    signal confirmRequested()

    function open(requestedMode: string): void {
        if (!Settings.enableScreenshots || root.active)
            return

        root.mode = root.modes.includes(requestedMode) ? requestedMode : "region"
        root.active = true
        root.done = false
        root.selecting = false
        root.hostMonitorName = Hyprland.focusedMonitor?.name ?? ""
        FocusService.capture()

        const stamp = Date.now()
        const names = Quickshell.screens.map(screen => screen.name)
        const files = {}
        for (const name of names)
            files[name] = `${root.frozenDirectory}/${name}-${stamp}.png`
        root.pendingFrozen = files

        freezeProcess.command = [
            "sh", "-c",
            'dir="$1"; stamp="$2"; save="$3"; shift 3; mkdir -p "$dir" "$save"; rm -f "$dir"/*.png; '
            + 'for name in "$@"; do grim -l 0 -o "$name" "$dir/$name-$stamp.png" & done; wait',
            "sh", root.frozenDirectory, String(stamp), root.saveDirectory, ...names
        ]
        freezeProcess.running = true
        layoutProcess.running = true
    }

    property var pendingFrozen: ({})

    function close(): void {
        if (!root.active)
            return

        root.visible = false
        root.selecting = false
        root.done = false
        doneTimer.stop()
        FocusService.restoreDelayed()
        cleanupTimer.restart()
    }

    function setMode(next: string): void {
        if (root.modes.includes(next) && !root.done)
            root.mode = next
    }

    function shiftMode(offset: int): void {
        const index = root.modes.indexOf(root.mode)
        root.setMode(root.modes[(index + offset + root.modes.length) % root.modes.length])
    }

    function fileName(): string {
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        return `${root.saveDirectory}/screenshot_${stamp}.png`
    }

    // Called once the shot is written.
    function saved(path: string): void {
        root.selecting = false
        root.lastFile = path
        Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path])
        root.done = true
        doneTimer.restart()
    }

    // The topmost window under a point, in global logical coordinates.
    function windowAt(x: real, y: real): var {
        return root.windows.find(window => x >= window.x && y >= window.y
            && x < window.x + window.width && y < window.y + window.height) ?? null
    }

    Process {
        id: freezeProcess
        onExited: exitCode => {
            if (!root.active)
                return
            if (exitCode !== 0) {
                console.warn("Screenshot: grim could not capture the screens")
                root.active = false
                FocusService.forget()
                return
            }
            root.frozen = root.pendingFrozen
            root.visible = true
            FocusService.hold()
        }
    }

    // Window and monitor geometry, read at the same moment as the freeze.
    Process {
        id: layoutProcess
        command: ["sh", "-c", "hyprctl -j monitors; echo; echo '\u001e'; hyprctl -j clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\u001e")
                try {
                    const monitorList = JSON.parse(parts[0])
                    const clients = JSON.parse(parts[1])
                    const found = {}
                    const shown = new Set()
                    for (const monitor of monitorList) {
                        found[monitor.name] = { x: monitor.x, y: monitor.y, scale: monitor.scale }
                        shown.add(monitor.activeWorkspace?.id)
                        if (monitor.specialWorkspace?.id)
                            shown.add(monitor.specialWorkspace.id)
                    }
                    root.monitors = found
                    root.windows = clients
                        .filter(client => client.mapped && !client.hidden
                            && shown.has(client.workspace?.id))
                        // Special workspaces sit above, then fullscreen and
                        // floating windows, then the most recently focused.
                        .sort((a, b) => (b.workspace.id < 0) - (a.workspace.id < 0)
                            || (b.fullscreen > 0) - (a.fullscreen > 0)
                            || b.floating - a.floating
                            || a.focusHistoryID - b.focusHistoryID)
                        .map(client => ({
                            x: client.at[0], y: client.at[1],
                            width: client.size[0], height: client.size[1],
                            title: client.title
                        }))
                } catch (error) {
                    root.monitors = {}
                    root.windows = []
                }
            }
        }
    }

    Timer {
        id: doneTimer
        interval: 1400
        onTriggered: root.close()
    }

    // After the island's closing morph: forget the overlay and its files.
    Timer {
        id: cleanupTimer
        interval: Theme.contentTransitionDuration * 2 + Theme.morphDuration + 60
        onTriggered: {
            root.active = false
            root.frozen = {}
            root.windows = []
            Quickshell.execDetached(["sh", "-c", 'rm -f "$1"/*.png', "sh", root.frozenDirectory])
        }
    }

    IpcHandler {
        target: "screenshot"

        function open(): void { root.open("region") }
        function region(): void { root.open("region") }
        function window(): void { root.open("window") }
        function screen(): void { root.open("screen") }
        function close(): void { root.close() }
    }
}
