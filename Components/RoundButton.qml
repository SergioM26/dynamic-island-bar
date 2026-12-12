import QtQuick
import "../Config"

// A round icon button: accent-filled when primary, gray otherwise. icon is a
// file name in Assets/Icons/status, without ".svg".
MouseArea {
    id: button

    property string icon
    property bool primary: false
    signal activated()

    width: Theme.timerControlSize
    height: width
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: activated()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        scale: button.pressed ? 0.94 : 1
        color: !button.enabled ? Theme.segmentTrackColor
            : button.primary
                ? (button.containsMouse ? Qt.lighter(Theme.accentColor, 1.08) : Theme.accentColor)
                : (button.containsMouse ? Theme.barButtonHoverColor : Theme.segmentTrackColor)

        Behavior on scale {
            NumberAnimation { duration: Theme.pressDuration }
        }
    }

    ColorizedIcon {
        anchors.centerIn: parent
        width: Theme.barIconSize + 2 * Theme.uiScale
        height: width
        source: Qt.resolvedUrl("../Assets/Icons/status/" + button.icon + ".svg")
        color: !button.enabled ? Theme.disabledIconColor
            : button.primary ? Theme.surfaceColor : Theme.primaryTextColor
    }
}
