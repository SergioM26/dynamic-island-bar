//@ pragma IconTheme Papirus-Dark
// Shell.qml
import Quickshell
import QtQuick
import "Services"

Scope {
    // Services used only through IPC; singletons load when first used.
    readonly property var ipcServices: [PowerProfileService]

    ScreenCorners {}
    Island {}
}
