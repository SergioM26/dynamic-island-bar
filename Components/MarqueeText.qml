import QtQuick
import "../Config"

Item {
    id: root

    required property string text
    property color color: Theme.primaryTextColor
    property string fontFamily: Theme.bodyFontFamily
    property real fontPixelSize: Theme.buttonFontSize
    property bool fontBold: false
    property bool animationEnabled: true
    property real synchronizedProgress: -1
    property real pixelsPerSecond: 32 * Theme.uiScale
    property int pauseDuration: 900
    property real localProgress: 0

    readonly property bool overflowing: label.implicitWidth > root.width
    readonly property real overflowDistance:
        Math.max(0, label.implicitWidth - root.width)

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    clip: true

    Text {
        id: label
        x: -root.overflowDistance * (root.synchronizedProgress >= 0
            ? root.synchronizedProgress : root.localProgress)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.color
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.bold: root.fontBold
        wrapMode: Text.NoWrap
    }

    SequentialAnimation {
        id: marquee
        running: root.animationEnabled && root.overflowing
            && root.synchronizedProgress < 0
        loops: Animation.Infinite

        PauseAnimation { duration: root.pauseDuration }

        NumberAnimation {
            target: root
            property: "localProgress"
            from: 0
            to: 1
            duration: Math.max(450,
                root.overflowDistance / Math.max(1, root.pixelsPerSecond) * 1000)
            easing.type: Easing.InOutSine
        }

        PauseAnimation { duration: root.pauseDuration }

        NumberAnimation {
            target: root
            property: "localProgress"
            from: 1
            to: 0
            duration: Math.max(350,
                root.overflowDistance / Math.max(1, root.pixelsPerSecond) * 650)
            easing.type: Easing.InOutSine
        }
    }

    onOverflowingChanged: {
        if (!overflowing)
            localProgress = 0
    }

    onAnimationEnabledChanged: {
        if (!animationEnabled)
            localProgress = 0
    }
}
