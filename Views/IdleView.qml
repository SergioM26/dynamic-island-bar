// IdleView.qml
import QtQuick
import "../Components"
import "../Config"
import "../Services"

Item {
    // ========================================================================
    // Properties
    // ========================================================================
    id: idle
    property bool expanded: false

    // ========================================================================
    // Content
    // ========================================================================

    // Beside the clock at rest: the most important state on the left and the
    // current activity on the right (see StatusService). Hidden while hovered.
    readonly property bool sidesVisible: !idle.expanded

    readonly property var stateIcons: ({
        lowBattery: "../Assets/Icons/status/battery-low.svg",
        muted: "../Assets/Icons/status/volume-x.svg",
        powerSaver: "../Assets/Icons/status/leaf.svg",
        performance: "../Assets/Icons/status/zap.svg"
    })
    property string shownState: ""

    // Keep the last icon while it fades out instead of blanking it at once.
    Connections {
        target: StatusService
        function onStateChanged() {
            if (StatusService.state !== "")
                idle.shownState = StatusService.state
        }
    }
    Component.onCompleted: shownState = StatusService.state

    ColorizedIcon {
        id: stateIcon
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: clockRow.left
        anchors.rightMargin: Theme.sideSlotGap
        width: Theme.statusIconSize
        height: Theme.statusIconSize
        source: idle.shownState !== "" ? Qt.resolvedUrl(idle.stateIcons[idle.shownState]) : ""
        color: idle.shownState === "lowBattery" ? Theme.alertColor : Theme.statusIconColor
        visible: opacity > 0
        opacity: idle.sidesVisible && StatusService.state !== "" ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    MediaBars {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: clockRow.right
        anchors.leftMargin: Theme.sideSlotGap
        running: visible
        visible: opacity > 0
        opacity: idle.sidesVisible && StatusService.activity === "media" ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    // Idle and hovered
    Row {
        id: clockRow
        anchors.centerIn: parent

        Column {
            ClockWidget {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                fontSize: idle.expanded ? Theme.expandedClockFontSize : Theme.clockFontSize
                fontColor: Theme.primaryTextColor
            }

            Item {
                width: date.implicitWidth
                height: idle.expanded ? date.implicitHeight : 0

                opacity: idle.expanded ? 1 : 0

                Behavior on height {
                    NumberAnimation {
                        duration: Theme.detailTransitionDuration
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.detailTransitionDuration
                    }
                }

                DateWidget {
                    id: date
                    anchors.horizontalCenter: parent.horizontalCenter
                    fontSize: Theme.dateFontSize
                    fontColor: Theme.primaryTextColor
                }
            }
        }
    }
}
