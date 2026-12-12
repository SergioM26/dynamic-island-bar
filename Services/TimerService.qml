pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../Config"

// A single countdown timer. It is set in the Calendar tab or over IPC, shows
// as a ring at rest and in the hover bar, and rings when it ends: the island
// says "Time's up" and a sound plays until it is dismissed.
Singleton {
    id: root

    // Length of the current (or last) timer, in seconds.
    property int duration: 0
    // Seconds left; updated a few times per second while running.
    property real remaining: 0
    property bool running: false
    property bool paused: false
    property bool ringing: false
    property string hostMonitorName: ""

    // Wall-clock end while running, so the countdown stays exact.
    property double endTime: 0

    readonly property bool active: running || paused
    // The island shows the "Time's up" alert while this is true.
    readonly property bool visible: ringing
    readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, remaining / duration)) : 0
    // Minutes offered as one-click presets in the Timer tab.
    readonly property var presets: [1, 5, 10, 15, 25, 30]
    // Longest time that can be set in the tab (99:59).
    readonly property int maximumDraft: 99 * 60 + 59
    // The time set in the Timer tab while no timer runs; it starts from the
    // last timer's length.
    property int draft: 5 * 60

    function setDraft(seconds: int): void {
        root.draft = Math.max(1, Math.min(root.maximumDraft, seconds))
    }

    function start(seconds: int): void {
        if (seconds <= 0)
            return
        root.ringing = false
        root.draft = Math.min(seconds, root.maximumDraft)
        root.duration = seconds
        root.remaining = seconds
        root.endTime = Date.now() + seconds * 1000
        root.paused = false
        root.running = true
    }

    function pause(): void {
        if (!root.running)
            return
        root.remaining = Math.max(0, (root.endTime - Date.now()) / 1000)
        root.running = false
        root.paused = true
    }

    function resume(): void {
        if (!root.paused)
            return
        root.endTime = Date.now() + root.remaining * 1000
        root.paused = false
        root.running = true
    }

    function togglePause(): void {
        if (root.running)
            root.pause()
        else
            root.resume()
    }

    function cancel(): void {
        root.running = false
        root.paused = false
        root.remaining = 0
    }

    function addMinute(): void {
        if (!root.active)
            return
        root.duration += 60
        root.remaining += 60
        root.endTime += 60000
    }

    // Takes a minute off, keeping at least a few seconds.
    function removeMinute(): void {
        if (!root.active || root.remaining <= 65)
            return
        root.duration = Math.max(60, root.duration - 60)
        root.remaining -= 60
        root.endTime -= 60000
    }

    function dismiss(): void {
        if (!root.ringing)
            return
        root.ringing = false
        soundRepeat.stop()
        FocusService.restoreDelayed()
    }

    function ring(): void {
        root.running = false
        root.paused = false
        root.remaining = 0
        FocusService.capture()
        root.hostMonitorName = FocusService.hostMonitorName
        root.ringing = true
        FocusService.hold()
        soundRepeat.count = 0
        root.playSound()
        soundRepeat.restart()
    }

    function playSound(): void {
        // The freedesktop sound theme's alarm, wherever the data dirs put it.
        Quickshell.execDetached(["sh", "-c",
            "for d in $(printf %s \"${XDG_DATA_DIRS:-/usr/share}\" | tr : ' '); do "
            + "f=\"$d/sounds/freedesktop/stereo/alarm-clock-elapsed.oga\"; "
            + "[ -f \"$f\" ] && exec pw-play \"$f\"; done"])
    }

    // "5m", "90s", "1h", "1h30m", or a bare number of minutes.
    function parseDuration(spec: string): int {
        const text = spec.trim().toLowerCase()
        if (/^\d+(\.\d+)?$/.test(text))
            return Math.round(parseFloat(text) * 60)
        let total = 0
        let matched = false
        const pattern = /(\d+(?:\.\d+)?)\s*(h|m|s)/g
        let match
        while ((match = pattern.exec(text)) !== null) {
            matched = true
            const value = parseFloat(match[1])
            total += match[2] === "h" ? value * 3600 : match[2] === "m" ? value * 60 : value
        }
        return matched ? Math.round(total) : 0
    }

    // "4:32", or "1:04:32" past an hour.
    function format(seconds: real): string {
        const whole = Math.max(0, Math.ceil(seconds))
        const hours = Math.floor(whole / 3600)
        const minutes = Math.floor(whole % 3600 / 60)
        const secs = whole % 60
        const pad = value => value < 10 ? "0" + value : "" + value
        return hours > 0
            ? hours + ":" + pad(minutes) + ":" + pad(secs)
            : minutes + ":" + pad(secs)
    }

    // "5 min timer", "90 s timer", "1 h 30 min timer".
    function describe(seconds: int): string {
        const hours = Math.floor(seconds / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        const secs = seconds % 60
        const parts = []
        if (hours > 0) parts.push(hours + " h")
        if (minutes > 0) parts.push(minutes + " min")
        if (secs > 0) parts.push(secs + " s")
        return parts.join(" ") + " timer"
    }

    Timer {
        interval: 250
        repeat: true
        running: root.running
        onTriggered: {
            root.remaining = Math.max(0, (root.endTime - Date.now()) / 1000)
            if (root.remaining <= 0)
                root.ring()
        }
    }

    // The sound repeats a few times while the alert is shown.
    Timer {
        id: soundRepeat
        property int count: 0
        interval: 4000
        repeat: true
        onTriggered: {
            count += 1
            if (count >= 3 || !root.ringing)
                stop()
            else
                root.playSound()
        }
    }

    IpcHandler {
        target: "timer"

        // e.g. "5m", "90s", "1h30m", or "10" for ten minutes.
        function start(spec: string): void { root.start(root.parseDuration(spec)) }
        function pause(): void { root.pause() }
        function resume(): void { root.resume() }
        function toggle(): void { root.togglePause() }
        function cancel(): void { root.cancel() }
        function dismiss(): void { root.dismiss() }
        function remaining(): string { return root.active ? root.format(root.remaining) : "" }
    }
}
