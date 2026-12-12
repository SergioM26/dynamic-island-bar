pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"

// A row of mutually exclusive choices with a sliding selection. Each option is
// { label, icon }. The selected one shows its icon and label in the accent.
Item {
    id: root

    required property var options
    property int currentIndex: -1
    // Draws a focus ring when keyboard navigation reached this control.
    property bool focusRing: false
    signal selected(int index)

    readonly property real segmentWidth: width / Math.max(1, options.length)

    implicitHeight: Theme.segmentHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.segmentRadius
        color: Theme.segmentTrackColor
        border.width: root.focusRing ? Theme.focusRingWidth : 0
        border.color: Theme.focusRingColor
    }

    Rectangle {
        visible: root.currentIndex >= 0
        x: Theme.segmentInset + root.currentIndex * root.segmentWidth
        y: Theme.segmentInset
        width: root.segmentWidth - Theme.segmentInset * 2
        height: root.height - Theme.segmentInset * 2
        radius: Theme.segmentRadius - Theme.segmentInset
        color: Theme.segmentSelectionColor

        Behavior on x {
            enabled: !Settings.reduceMotion
            SpringAnimation {
                spring: Theme.morphSpring
                damping: Theme.morphDamping
                epsilon: 0.25
            }
        }
    }

    Row {
        anchors.fill: parent

        Repeater {
            model: root.options

            MouseArea {
                id: segment
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex
                readonly property color tint: current ? Theme.accentColor
                    : containsMouse ? Theme.primaryTextColor : Theme.statusIconColor

                width: root.segmentWidth
                height: root.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selected(index)

                Row {
                    anchors.centerIn: parent
                    spacing: 6 * Theme.uiScale

                    ColorizedIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.barIconSize
                        height: width
                        source: segment.modelData.icon
                        color: segment.tint
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.label
                        color: segment.current ? Theme.primaryTextColor : segment.tint
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.barTextFontSize
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }

    // Wheel or touchpad: the previous (up) or next (down) option.
    WheelArea {
        anchors.fill: parent
        onStepped: direction => {
            const next = Math.max(0, Math.min(root.options.length - 1,
                root.currentIndex - direction))
            if (next !== root.currentIndex)
                root.selected(next)
        }
    }
}
