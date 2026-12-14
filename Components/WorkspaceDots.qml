pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import "../Config"
import "../Services"

// One dot per workspace on a monitor; the current one is a wider accent
// pill. Clicking a dot focuses that workspace. Used in the hover bar and in
// the notice shown when the workspace changes.
Row {
    id: root

    property string screenName: ""
    // Workspace shown as current; -1 follows Hyprland. The workspace notice
    // holds the previous one for a moment so the pill visibly slides over.
    property int currentId: -1
    property bool interactive: true

    readonly property var workspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0
            && (workspace.monitor?.name ?? "") === root.screenName)
        .sort((a, b) => a.id - b.id)

    spacing: 0

    Repeater {
        model: root.workspaces

        MouseArea {
            id: dot
            required property var modelData
            readonly property bool current: root.currentId >= 0
                ? modelData.id === root.currentId : modelData.active

            width: Theme.workspaceDotHitWidth
                + (current ? Theme.workspaceActiveDotWidth - Theme.workspaceDotSize : 0)
            height: Theme.barButtonHeight
            enabled: root.interactive
            hoverEnabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: WorkspaceService.focus(dot.modelData.id)

            Behavior on width {
                NumberAnimation {
                    duration: Theme.detailTransitionDuration
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: dot.current ? Theme.workspaceActiveDotWidth : Theme.workspaceDotSize
                height: Theme.workspaceDotSize
                radius: height / 2
                // Red: a window there asked for attention.
                color: dot.current ? Theme.accentColor
                    : dot.modelData.urgent ? Theme.alertColor
                    : dot.containsMouse ? Theme.primaryTextColor
                    : Theme.statusIconColor

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.detailTransitionDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.detailTransitionDuration }
                }
            }
        }
    }
}
