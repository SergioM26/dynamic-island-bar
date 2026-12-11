// ClockWidget.qml
import QtQuick
import "../Services"
import "../Config"

Text {
    readonly property string time: TimeService.time
    required property real fontSize
    required property color fontColor
    Behavior on font.pixelSize{
        NumberAnimation {
            duration: Theme.morphDuration
            easing.type: Easing.OutCubic
        }
    }

    font.pixelSize : fontSize
    font.family : Theme.dataFontFamily
    font.weight: Theme.clockFontWeight
    font.letterSpacing: Theme.clockLetterSpacing
    // Tabular figures keep the clock from shifting as digits change.
    font.features: { "tnum": 1 }
    color: fontColor 
    text : time 
}
