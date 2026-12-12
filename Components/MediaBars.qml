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
        // Start delay of each bar, and its height when still (paused).
        model: [{ delay: 0, still: 0.55 }, { delay: 280, still: 1 }, { delay: 140, still: 0.4 }]

        Rectangle {
            id: bar
            required property var modelData

            anchors.verticalCenter: parent.verticalCenter
            width: bars.barWidth
            height: bars.minimumHeight
            radius: width / 2
            color: bars.color

            // Still bars keep a fixed shape instead of freezing mid-motion.
            Binding on height {
                when: !bars.running
                value: bars.minimumHeight
                    + (bars.maximumHeight - bars.minimumHeight) * bar.modelData.still
                restoreMode: Binding.RestoreNone
            }

            SequentialAnimation on height {
                running: bars.running && !Settings.reduceMotion
                loops: Animation.Infinite
                alwaysRunToEnd: false

                PauseAnimation { duration: bar.modelData.delay }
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
