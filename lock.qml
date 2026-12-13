//@ pragma IconTheme Papirus-Dark
// DIBAR's lock screen, run as its own Quickshell instance so that a reload or
// an error in DIBAR can never leave the session locked:
//   qs -p ~/.config/quickshell/lock.qml
// DIBAR_LOCK_PREVIEW=1 shows it in a normal window without locking, for
// development.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Lock"

ShellRoot {
    id: root

    readonly property bool preview: Quickshell.env("DIBAR_LOCK_PREVIEW") === "1"

    LockContext {
        id: lockContext
        preview: root.preview
        instant: Quickshell.env("DIBAR_LOCK_INSTANT") === "1"

        onUnlocked: {
            if (root.preview) {
                Qt.quit()
                return
            }
            sessionLock.locked = false
            quitTimer.start()
        }
    }

    // Lets DIBAR tell that a lock is already running.
    IpcHandler {
        target: "lock"

        function ping(): string { return "locked" }
    }

    Timer {
        id: quitTimer
        interval: 200
        onTriggered: Qt.quit()
    }

    WlSessionLock {
        id: sessionLock
        // Waits for the wallpapers, so the first frame shown is the final one.
        locked: !root.preview && lockContext.ready

        WlSessionLockSurface {
            id: lockSurface
            color: "black"

            LockSurface {
                anchors.fill: parent
                context: lockContext
                screenName: lockSurface.screen?.name ?? ""
            }
        }
    }

    Loader {
        active: root.preview

        sourceComponent: FloatingWindow {
            implicitWidth: 1280
            implicitHeight: 800
            color: "black"
            title: "DIBAR lock preview"

            LockSurface {
                anchors.fill: parent
                context: lockContext
                screenName: "eDP-1"
            }
        }
    }
}
