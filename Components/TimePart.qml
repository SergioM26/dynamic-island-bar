import QtQuick
import "../Config"

// Two digits of a time (minutes or seconds). While settable, the wheel over
// it changes it and it lights up on hover.
Text {
    id: root

    property bool settable: false
    property color baseColor: Theme.primaryTextColor
    signal adjusted(int direction)

    color: root.settable && wheel.containsMouse ? Theme.accentColor : root.baseColor
    font.family: Theme.displayFontFamily
    font.pixelSize: Theme.timerTimeFontSize
    font.weight: Font.DemiBold
    font.features: { "tnum": 1 }

    WheelArea {
        id: wheel
        anchors.fill: parent
        anchors.margins: -4 * Theme.uiScale
        enabled: root.settable
        hoverEnabled: true
        minInterval: 40
        onStepped: direction => root.adjusted(direction)
    }
}
