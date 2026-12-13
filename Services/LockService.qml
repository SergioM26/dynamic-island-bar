pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../Config"

// Locks the session. With the built-in lock, the island first turns into a
// padlock, then lock.qml starts as its own Quickshell instance with the
// padlock in the same place. A second lock is never started while one runs.
Singleton {
    id: root

    // True while the island shows the padlock, before the lock covers it.
    property bool visible: false
    // The padlock's shackle snaps shut once the island has its shape.
    property bool shut: false
    property string hostMonitorName: ""

    readonly property string lockPath: Quickshell.shellDir + "/lock.qml"
    // The packaged command sets DIBAR_QS to its own Quickshell binary.
    readonly property string quickshell: Quickshell.env("DIBAR_QS") || "qs"

    function lock(): void {
        if (!Settings.useBuiltinLock) {
            Quickshell.execDetached(Settings.lockCommand)
            return
        }
        if (root.visible)
            return

        root.hostMonitorName = Hyprland.focusedMonitor?.name ?? ""
        root.shut = false
        root.visible = true
        shutDelay.restart()
        launchDelay.restart()
    }

    // Old content out, the island morphs, the padlock fades in open.
    Timer {
        id: shutDelay
        interval: Theme.contentTransitionDuration * 2 + Theme.morphDuration + 60
        onTriggered: root.shut = true
    }

    // Once the shackle has shut, start the lock unless one already answers on
    // its IPC.
    Timer {
        id: launchDelay
        interval: shutDelay.interval + 220
        onTriggered: {
            Quickshell.execDetached([
                "sh", "-c",
                "\"$0\" ipc -p \"$1\" call lock ping >/dev/null 2>&1 || exec \"$0\" -p \"$1\"",
                root.quickshell, root.lockPath
            ])
            hideDelay.restart()
        }
    }

    // By now the lock covers the screen; the island goes back to the clock
    // underneath, ready for when it is unlocked.
    Timer {
        id: hideDelay
        interval: 1500
        onTriggered: {
            root.visible = false
            root.shut = false
        }
    }

    IpcHandler {
        target: "session"

        function lock(): void { root.lock() }
    }
}
