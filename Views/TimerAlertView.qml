import QtQuick
import "../Components"
import "../Config"
import "../Services"

// "Time's up": shown when the timer ends, with the ring pulsing. A click or
// Esc, Enter, or Space dismisses it.
FocusScope {
    id: root

    focus: true

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Escape:
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
        case Qt.Key_Q:
            TimerService.dismiss()
            event.accepted = true
            break
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 12 * Theme.uiScale

        TimerRing {
            id: ring
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.timerAlertRingSize
            height: width
            lineWidth: 3 * Theme.uiScale
            progress: 1

            SequentialAnimation on opacity {
                running: TimerService.ringing && !Settings.reduceMotion
                loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1 * Theme.uiScale

            Text {
                text: "Time's up"
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabTitleFontSize
                font.weight: Font.DemiBold
            }

            Text {
                text: TimerService.describe(TimerService.duration)
                color: Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabCaptionFontSize
                font.weight: Font.Medium
            }
        }
    }

    TapHandler {
        onTapped: TimerService.dismiss()
    }

    function opened(): void {
        if (TimerService.ringing)
            Qt.callLater(root.forceActiveFocus)
    }

    Component.onCompleted: opened()

    Connections {
        target: TimerService

        function onRingingChanged() {
            root.opened()
        }
    }
}
