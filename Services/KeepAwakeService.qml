pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keep awake: while active, the island's windows hold a Wayland idle
// inhibitor, so idle daemons (hypridle, swayidle) do not dim, lock, or
// suspend. It lasts until turned off and is not kept across restarts.
Singleton {
    id: root

    property bool active: false

    function toggle(): void {
        root.active = !root.active
    }

    IpcHandler {
        target: "keepAwake"

        function toggle(): void { root.toggle() }
        function enable(): void { root.active = true }
        function disable(): void { root.active = false }
        function isActive(): bool { return root.active }
    }
}
