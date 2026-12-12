import QtQuick
import "../Config"

// Icon and label button, for toolbars inside a view.
MouseArea {
    id: toolbarButton
    property string icon
    property string label
    signal activated()

    width: buttonRow.implicitWidth + 20 * Theme.uiScale
    height: Theme.tabButtonSize
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: activated()

    Rectangle {
        anchors.fill: parent
        radius: Theme.barButtonRadius
        color: Theme.barButtonHoverColor
        opacity: toolbarButton.containsMouse ? 1 : 0
    }

    Row {
        id: buttonRow
        anchors.centerIn: parent
        spacing: 6 * Theme.uiScale

        ColorizedIcon {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.barIconSize - 2 * Theme.uiScale
            height: width
            source: Qt.resolvedUrl("../Assets/Icons/status/" + toolbarButton.icon + ".svg")
            color: toolbarButton.containsMouse ? Theme.primaryTextColor : Theme.statusIconColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: toolbarButton.label
            color: toolbarButton.containsMouse ? Theme.primaryTextColor : Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.tabCaptionFontSize
            font.weight: Font.DemiBold
        }
    }
}
