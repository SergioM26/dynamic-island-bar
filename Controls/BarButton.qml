import QtQuick
import "../Components"
import "../Config"

// A compact hover-bar button: an icon, optional text, and a soft highlight.
MouseArea {
    id: button

    property url icon: ""
    property string text: ""
    property color color: Theme.statusIconColor
    property url secondaryIcon: ""
    property color secondaryColor: Theme.statusIconColor
    // Shows the moving media bars in place of the icon.
    property bool mediaBars: false
    property bool barsMoving: true
    // Shows a timer ring (0..1) in place of the icon; -1 hides it.
    property real ringProgress: -1

    // Left click.
    signal activated()
    signal rightClicked()

    implicitWidth: content.implicitWidth + Theme.barButtonPadding * 2
    implicitHeight: Theme.barButtonHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            button.rightClicked()
        else
            button.activated()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.barButtonRadius
        color: Theme.barButtonHoverColor
        opacity: button.containsMouse ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.pressDuration }
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 4 * Theme.uiScale

        ColorizedIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: !button.mediaBars && button.ringProgress < 0
            width: Theme.barIconSize
            height: Theme.barIconSize
            source: button.icon
            color: button.color
        }

        TimerRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.ringProgress >= 0
            width: Theme.barIconSize - 2 * Theme.uiScale
            height: width
            progress: Math.max(0, button.ringProgress)
            color: button.color
        }

        MediaBars {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.mediaBars
            running: visible && button.barsMoving
            color: button.color
        }

        ColorizedIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.secondaryIcon.toString() !== ""
            width: Theme.barIconSize - 2 * Theme.uiScale
            height: width
            source: button.secondaryIcon
            color: button.secondaryColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            text: button.text
            color: button.color
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.barTextFontSize
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
}
