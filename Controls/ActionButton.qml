import QtQuick
import "../Config"

Rectangle {
    id: button

    required property string label
    property bool primary: false
    signal clicked()

    implicitWidth: labelText.implicitWidth + Theme.buttonHorizontalPadding * 2
    implicitHeight: Theme.buttonHeight
    activeFocusOnTab: true
    radius: Theme.buttonRadius
    color: primary && !enabled
        ? Theme.segmentTrackColor
        : primary
        ? (buttonTap.pressed ? Qt.darker(Theme.accentColor, 1.15)
            : hovered.hovered ? Qt.lighter(Theme.accentColor, 1.08) : Theme.accentColor)
        : buttonTap.pressed
            ? Theme.segmentSelectionColor
            : hovered.hovered ? Theme.barButtonHoverColor
                : Theme.segmentTrackColor
    border.width: activeFocus ? Math.max(1, Theme.uiScale) : 0
    border.color: primary ? Theme.surfaceColor : Theme.focusRingColor
    scale: buttonTap.pressed ? 0.98 : 1

    Behavior on color {
        ColorAnimation { duration: Theme.contentTransitionDuration }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Theme.pressDuration
            easing.type: Easing.OutCubic
        }
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        text: button.label
        color: !button.enabled ? Theme.disabledIconColor
            : button.primary ? Theme.surfaceColor : Theme.primaryTextColor
        font.family: Theme.displayFontFamily
        font.weight: Font.DemiBold
        font.pixelSize: Theme.buttonFontSize
    }

    HoverHandler {
        id: hovered
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: buttonTap
        onTapped: button.clicked()
    }

    Keys.onReturnPressed: event => {
        button.clicked()
        event.accepted = true
    }
    Keys.onEnterPressed: event => {
        button.clicked()
        event.accepted = true
    }
    Keys.onSpacePressed: event => {
        button.clicked()
        event.accepted = true
    }
}
