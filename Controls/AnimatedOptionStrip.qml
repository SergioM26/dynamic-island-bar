import QtQuick
import "../Components"
import "../Config"

FocusScope {
    id: root

    required property var options
    property int selectedIndex: 0
    property int activeIndex: -1
    property bool confirming: false
    // Options marked destructive (restart, power off) ask twice: the first
    // press arms them (red, "Press again"), the second runs them. Waiting,
    // moving, or Esc disarms.
    property int armedIndex: -1
    readonly property bool armed: armedIndex >= 0
    signal activated(int index)
    signal confirmationStarted()
    signal cancelRequested()

    readonly property real contentWidth: Theme.sessionButtonSize * options.length
        + Theme.sessionButtonSpacing * (options.length - 1)
    implicitWidth: contentWidth
    implicitHeight: Theme.optionStripHeight

    function requestActivation(index: int): void {
        if (confirming)
            return

        if (options[index]?.destructive && armedIndex !== index) {
            selectedIndex = index
            armedIndex = index
            disarmTimer.restart()
            return
        }

        armedIndex = -1
        disarmTimer.stop()
        selectedIndex = index
        // An immediate option has its own animation (Lock turns the island
        // into a padlock), so it skips centering and the confirmation label.
        if (options[index]?.immediate) {
            activated(index)
            return
        }
        confirmationStarted()
        confirmationTimer.restart()
    }

    function selectOffset(offset: int): void {
        selectedIndex = (selectedIndex + offset + options.length) % options.length
    }

    Keys.onLeftPressed: event => {
        if (!confirming) selectOffset(-1)
        event.accepted = true
    }
    Keys.onRightPressed: event => {
        if (!confirming) selectOffset(1)
        event.accepted = true
    }
    Keys.onTabPressed: event => {
        if (!confirming) selectOffset(1)
        event.accepted = true
    }
    Keys.onBacktabPressed: event => {
        if (!confirming) selectOffset(-1)
        event.accepted = true
    }
    Keys.onReturnPressed: event => { requestActivation(selectedIndex); event.accepted = true }
    Keys.onEnterPressed: event => { requestActivation(selectedIndex); event.accepted = true }
    Keys.onSpacePressed: event => { requestActivation(selectedIndex); event.accepted = true }
    Keys.onEscapePressed: event => {
        if (armed)
            armedIndex = -1
        else if (!confirming)
            cancelRequested()
        event.accepted = true
    }
    // Vim keys: h/l move, q closes.
    Keys.onPressed: event => {
        if (confirming || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier)))
            return
        switch (event.key) {
        case Qt.Key_H:
            selectOffset(-1)
            break
        case Qt.Key_L:
            selectOffset(1)
            break
        case Qt.Key_Q:
            cancelRequested()
            break
        default:
            return
        }
        event.accepted = true
    }

    Timer {
        id: disarmTimer
        interval: 3000
        onTriggered: root.armedIndex = -1
    }

    readonly property real iconTop: Theme.optionStripTopPadding

    // Only the step between options springs. The strip's own position follows
    // the island's width directly, so the selection never lags behind the
    // icons while the island is still resizing.
    property real selectionOffset: selectedIndex
        * (Theme.sessionButtonSize + Theme.sessionButtonSpacing)

    Behavior on selectionOffset {
        enabled: !Settings.reduceMotion
        SpringAnimation {
            spring: 4.5
            damping: 0.42
            epsilon: 0.15
        }
    }

    Rectangle {
        id: selection
        z: 0
        x: (root.width - root.contentWidth) / 2 + root.selectionOffset
        y: root.iconTop
        width: Theme.sessionButtonSize
        height: Theme.sessionButtonSize
        radius: width / 2
        color: root.armed ? Theme.alertColor : Theme.accentColor
        opacity: root.confirming ? 0 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.contentTransitionDuration }
        }

        transform: Scale {
            id: selectionScale
            origin.x: selection.width / 2
            origin.y: selection.height / 2
        }

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    SequentialAnimation {
        id: rollFeedback

        ParallelAnimation {
            NumberAnimation {
                target: selectionScale
                property: "xScale"
                to: 1.12
                duration: 85
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: selectionScale
                property: "yScale"
                to: 0.9
                duration: 85
                easing.type: Easing.OutQuad
            }
        }

        ParallelAnimation {
            SpringAnimation {
                target: selectionScale
                property: "xScale"
                to: 1
                spring: 5
                damping: 0.5
            }
            SpringAnimation {
                target: selectionScale
                property: "yScale"
                to: 1
                spring: 5
                damping: 0.5
            }
        }
    }

    Row {
        id: optionRow
        z: 1
        x: (root.width - root.contentWidth) / 2
        y: root.iconTop
        spacing: Theme.sessionButtonSpacing

        Repeater {
            model: root.options

            Item {
                required property var modelData
                required property int index
                width: Theme.sessionButtonSize
                height: Theme.sessionButtonSize
                opacity: root.confirming ? 0 : 1
                scale: optionTap.pressed ? 0.94 : 1

                Behavior on opacity {
                    NumberAnimation { duration: Theme.contentTransitionDuration }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.pressDuration
                        easing.type: Easing.OutCubic
                    }
                }

                ColorizedIcon {
                    anchors.centerIn: parent
                    width: modelData.iconSize * Theme.uiScale
                    height: modelData.iconSize * Theme.uiScale
                    source: modelData.icon
                    color: root.selectedIndex === index && !root.confirming
                        ? Theme.surfaceColor
                        : Theme.sessionIconColor

                    Behavior on color {
                        ColorAnimation { duration: Theme.contentTransitionDuration }
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 5 * Theme.uiScale
                    width: 4 * Theme.uiScale
                    height: width
                    radius: width / 2
                    visible: root.activeIndex === index && !root.confirming
                    color: root.selectedIndex === index
                        ? Theme.surfaceColor : Theme.primaryTextColor
                }

                HoverHandler {
                    enabled: !root.confirming
                    cursorShape: Qt.PointingHandCursor
                    onHoveredChanged: {
                        if (hovered)
                            root.selectedIndex = index
                    }
                }

                TapHandler {
                    id: optionTap
                    enabled: !root.confirming
                    onTapped: root.requestActivation(index)
                }
            }
        }
    }

    ColorizedIcon {
        id: confirmationIcon
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.iconTop + (Theme.sessionButtonSize - height) / 2
        width: (root.options[root.selectedIndex]?.iconSize ?? 0) * Theme.uiScale
        height: width
        source: root.options[root.selectedIndex]?.icon ?? ""
        color: root.options[root.selectedIndex]?.destructive
            ? Theme.alertColor : Theme.sessionIconColor
        visible: opacity > 0
        opacity: root.confirming ? 1 : 0

        transform: Translate {
            x: root.confirming ? 0
                : optionRow.x
                    + root.selectedIndex
                        * (Theme.sessionButtonSize + Theme.sessionButtonSpacing)
                    + Theme.sessionButtonSize / 2
                    - root.width / 2

            Behavior on x {
                NumberAnimation {
                    duration: Theme.optionCenterDuration
                    easing.type: Easing.OutCubic
                }
            }
        }

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.optionStripLabelTop
        text: root.confirming
            ? root.options[root.selectedIndex]?.confirmationLabel
                ?? root.options[root.selectedIndex]?.name
                ?? ""
            : root.armed
                ? root.options[root.armedIndex]?.armedLabel ?? "Press again"
                : root.options[root.selectedIndex]?.name ?? ""
        color: root.armed ? Theme.alertColor : Theme.primaryTextColor
        font.family: Theme.displayFontFamily
        font.weight: Font.Medium
        font.pixelSize: Theme.optionLabelFontSize
    }

    Timer {
        id: confirmationTimer
        interval: Theme.optionConfirmDuration
        onTriggered: root.activated(root.selectedIndex)
    }

    onSelectedIndexChanged: {
        if (armedIndex !== selectedIndex)
            armedIndex = -1
        if (!confirming && !Settings.reduceMotion)
            rollFeedback.restart()
    }

    onConfirmingChanged: {
        if (!confirming)
            confirmationTimer.stop()
    }
}
