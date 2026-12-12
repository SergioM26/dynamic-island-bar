import QtQuick
import Quickshell.Hyprland
import "../Components"
import "../Config"
import "../Services"

// Shown briefly when the workspace changes: the same dots as the hover bar.
// It opens on the previous workspace and the pill then slides to the new one,
// so the change is visible.
Item {
    id: root

    // Set, not bound: it must keep the previous workspace until slideDelay.
    property int shownId: -1

    Component.onCompleted: shownId = Hyprland.focusedWorkspace?.id ?? -1

    WorkspaceDots {
        anchors.centerIn: parent
        screenName: WorkspaceService.monitorName
        currentId: root.shownId
        interactive: false
    }

    Timer {
        id: slideDelay
        interval: Theme.workspaceSlideDelay
        onTriggered: root.shownId = Hyprland.focusedWorkspace?.id ?? -1
    }

    Connections {
        target: WorkspaceService

        function onWorkspaceActivated() {
            slideDelay.restart()
        }
    }
}
