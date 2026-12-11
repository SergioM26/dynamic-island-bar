import QtQuick
import "../Config"

// Three small bars that rise and fall while media is playing.
Row {
    id: bars

    property bool running: true
    property color color: Theme.accentColor
    property real barWidth: 3 * Theme.uiScale
    property real minimumHeight: 4 * Theme.uiScale
    property real maximumHeight: 13 * Theme.uiScale

    spacing: 2 * Theme.uiScale
    height: maximumHeight

    Repeater {
        model: [0, 280, 140]

        Rectangle {
            id: bar
            required property int modelData

            anchors.verticalCenter: parent.verticalCenter
            width: bars.barWidth
            height: bars.minimumHeight
            radius: width / 2
            color: bars.color

            SequentialAnimation on height {
                running: bars.running && !Settings.reduceMotion
                loops: Animation.Infinite
                alwaysRunToEnd: false

                PauseAnimation { duration: bar.modelData }
                NumberAnimation {
                    to: bars.maximumHeight
                    duration: 420
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: bars.minimumHeight
                    duration: 420
                    easing.type: Easing.InOutSine
                }
            }
        }
    }
}
