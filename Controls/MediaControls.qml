import QtQuick
import "../Components"
import "../Config"
import "../Services"

FocusScope {
    id: root

    property var player
    signal cancelRequested()

    readonly property bool hasPlayer: player !== null
    implicitWidth: buttonRow.implicitWidth
    implicitHeight: Theme.mediaPrimaryButtonSize

    Keys.priority: Keys.BeforeItem
    Keys.onEscapePressed: event => {
        root.cancelRequested()
        event.accepted = true
    }
    Keys.onSpacePressed: event => {
        MediaService.playPause()
        event.accepted = true
    }
    Keys.onLeftPressed: event => {
        if (event.modifiers & Qt.ControlModifier) {
            MediaService.previous()
            event.accepted = true
        }
    }
    Keys.onRightPressed: event => {
        if (event.modifiers & Qt.ControlModifier) {
            MediaService.next()
            event.accepted = true
        }
    }
    // Ctrl+Tab is left to the tabbed views.
    // Vim style: h/l previous and next track, j/k switch player.
    Keys.onPressed: event => {
        if (event.modifiers !== Qt.NoModifier)
            return

        switch (event.key) {
        case Qt.Key_H: MediaService.previous(); break
        case Qt.Key_L: MediaService.next(); break
        case Qt.Key_J: MediaService.selectOffset(1); break
        case Qt.Key_K: MediaService.selectOffset(-1); break
        default: return
        }
        event.accepted = true
    }
    Keys.onTabPressed: event => {
        // Specific key handlers accept by default; pass Ctrl+Tab on.
        if (event.modifiers & Qt.ControlModifier) {
            event.accepted = false
            return
        }
        MediaService.selectOffset(1)
        event.accepted = true
    }
    Keys.onBacktabPressed: event => {
        if (event.modifiers & Qt.ControlModifier) {
            event.accepted = false
            return
        }
        MediaService.selectOffset(-1)
        event.accepted = true
    }
    Keys.onReturnPressed: event => {
        MediaService.playPause()
        event.accepted = true
    }
    Keys.onEnterPressed: event => {
        MediaService.playPause()
        event.accepted = true
    }

    Row {
        id: buttonRow
        anchors.centerIn: parent
        spacing: Theme.mediaButtonSpacing

        Repeater {
            model: [
                {
                    icon: Qt.resolvedUrl("../Assets/Icons/lucide/skip-back.svg"),
                    enabled: root.hasPlayer && root.player.canGoPrevious
                },
                {
                    icon: root.hasPlayer && root.player.isPlaying
                        ? Qt.resolvedUrl("../Assets/Icons/lucide/pause.svg")
                        : Qt.resolvedUrl("../Assets/Icons/lucide/play.svg"),
                    enabled: root.hasPlayer && root.player.canTogglePlaying
                },
                {
                    icon: Qt.resolvedUrl("../Assets/Icons/lucide/skip-forward.svg"),
                    enabled: root.hasPlayer && root.player.canGoNext
                }
            ]

            Item {
                id: optionDelegate

                required property var modelData
                required property int index
                width: Theme.mediaControlHitSize
                height: width

                Rectangle {
                    id: buttonSurface
                    anchors.centerIn: parent
                    width: optionDelegate.index === 1
                        ? Theme.mediaPrimaryButtonSize : Theme.mediaButtonSize
                    height: width
                    radius: width / 2
                    color: optionDelegate.index === 1
                        ? (buttonTap.pressed
                            ? Theme.primaryPressedColor : Theme.primaryFillColor)
                        : buttonTap.pressed
                            ? Theme.interactivePressedColor
                            : buttonHover.hovered
                                ? Theme.interactiveSurfaceColor : "transparent"
                    opacity: optionDelegate.modelData.enabled
                        ? 1 : Theme.mediaDisabledOpacity
                    scale: buttonTap.pressed ? 0.92 : 1

                    Behavior on color {
                        ColorAnimation { duration: Theme.contentTransitionDuration }
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: Theme.pressDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: optionDelegate.index === 1
                            ? Theme.mediaPrimaryIconSize : Theme.mediaButtonIconSize
                        height: width
                        source: optionDelegate.modelData.icon
                        color: optionDelegate.index === 1
                            ? Theme.surfaceColor : Theme.primaryTextColor
                    }

                    HoverHandler {
                        id: buttonHover
                        enabled: optionDelegate.modelData.enabled
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: buttonTap
                        enabled: optionDelegate.modelData.enabled
                        onTapped: {
                            if (optionDelegate.index === 0)
                                MediaService.previous()
                            else if (optionDelegate.index === 1)
                                MediaService.playPause()
                            else
                                MediaService.next()
                        }
                    }
                }
            }
        }
    }
}
