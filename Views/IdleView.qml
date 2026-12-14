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
    property string screenName: ""
    // Width the hover bar needs; the controller sizes the island from it.
    readonly property real hoverBarWidth: hoverBar.barWidth

    // ========================================================================
    // Content
    // ========================================================================

    // Beside the clock at rest: the most important state on the left and the
    // current activity on the right (see StatusService). Hidden while hovered.
    readonly property bool sidesVisible: !idle.expanded

    readonly property var stateIcons: ({
        lowBattery: "../Assets/Icons/status/battery-low.svg",
        muted: "../Assets/Icons/status/volume-x.svg",
        dnd: "../Assets/Icons/status/moon.svg",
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

    // A running timer: a ring that empties, dimmed while paused, pulsing
    // when it has ended.
    TimerRing {
        id: restRing
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: clockRow.right
        anchors.leftMargin: Theme.sideSlotGap
        progress: TimerService.ringing ? 1 : TimerService.progress
        color: TimerService.paused ? Theme.statusIconColor : Theme.accentColor
        visible: opacity > 0
        opacity: idle.sidesVisible && StatusService.activity === "timer"
            ? (TimerService.ringing ? pulse.value : 1) : 0

        Behavior on opacity {
            enabled: !TimerService.ringing
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    QtObject {
        id: pulse
        property real value: 1
    }

    SequentialAnimation {
        running: TimerService.ringing && !Settings.reduceMotion
        loops: Animation.Infinite
        onStopped: pulse.value = 1
        NumberAnimation { target: pulse; property: "value"; to: 0.25; duration: 500; easing.type: Easing.InOutSine }
        NumberAnimation { target: pulse; property: "value"; to: 1; duration: 500; easing.type: Easing.InOutSine }
    }

    // A window asking for attention.
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: clockRow.right
        anchors.leftMargin: Theme.sideSlotGap + (Theme.statusIconSize - width) / 2
        width: 8 * Theme.uiScale
        height: width
        radius: width / 2
        color: Theme.alertColor
        visible: opacity > 0
        opacity: idle.sidesVisible && StatusService.activity === "attention" ? 1 : 0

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

    // Hovered: the full bar. Its groups stay in place while the island's
    // edges reveal them, and they fade with the same progress as the shape.
    HoverBar {
        id: hoverBar
        anchors.fill: parent
        screenName: idle.screenName
        clockWidth: clock.implicitWidth
        visible: opacity > 0
        opacity: Math.max(0, Math.min(1, (idle.hoverProgress - 0.3) / 0.5))
    }

    // One clock for both states. It sits centered at rest and slides to its
    // place in the hover bar with the same spring as the island, so it moves
    // with the shape instead of jumping.
    property real hoverProgress: expanded ? 1 : 0

    Behavior on hoverProgress {
        SpringAnimation {
            spring: Theme.morphSpring
            damping: Theme.morphDamping
            epsilon: 0.002
        }
    }

    Item {
        id: clockRow
        width: clock.implicitWidth
        height: clock.implicitHeight
        anchors.verticalCenter: parent.verticalCenter
        x: (idle.width - width) / 2 * (1 - idle.hoverProgress)
            + hoverBar.clockX * idle.hoverProgress

        ClockWidget {
            id: clock
            fontSize: Theme.clockFontSize
            fontColor: Theme.primaryTextColor
        }
    }
}
