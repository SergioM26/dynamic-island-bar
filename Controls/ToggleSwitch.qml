import QtQuick
import "../Config"

// An on/off switch. The track turns the accent color when on.
MouseArea {
    id: root

    property bool checked: false
    property bool focusRing: false
    signal toggled()

    implicitWidth: Theme.switchWidth
    implicitHeight: Theme.switchHeight
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accentColor : Theme.switchTrackColor
        border.width: root.focusRing ? Theme.focusRingWidth : 0
        border.color: Theme.focusRingColor

        Behavior on color {
            ColorAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Rectangle {
        readonly property real inset: 3 * Theme.uiScale
        width: root.height - inset * 2
        height: width
        radius: width / 2
        y: inset
        x: root.checked ? root.width - width - inset : inset
        color: Theme.primaryTextColor

        Behavior on x {
            enabled: !Settings.reduceMotion
            SpringAnimation {
                spring: Theme.morphSpring
                damping: Theme.morphDamping
                epsilon: 0.25
            }
        }
    }
}
