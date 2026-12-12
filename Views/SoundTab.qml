pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"
import "../Services"

// Sound tab: output volume, microphone, and brightness for each monitor.
// Clicking a speaker or microphone icon mutes it. Keyboard: Up/Down, Tab, or
// j/k move between rows, Left/Right or h/l adjust, Space or M mutes the
// focused row, which is highlighted once the keyboard is used.
FocusScope {
    id: root

    property int focusIndex: 0
    property bool keyboardUsed: false

    function icon(name: string): url {
        return Qt.resolvedUrl("../Assets/Icons/lucide/" + name + ".svg")
    }

    readonly property var rows: {
        const list = [
            {
                value: () => VolumeService.volume / VolumeService.maximumVolume,
                boost: 1 / VolumeService.maximumVolume,
                percent: () => VolumeService.volume,
                muted: () => VolumeService.muted,
                set: value => {
                    if (VolumeService.muted)
                        VolumeService.setMuted(false)
                    VolumeService.setVolume(value * VolumeService.maximumVolume)
                },
                step: Settings.volumeStep / VolumeService.maximumVolume,
                toggleMute: () => VolumeService.toggleMuted(),
                icon: () => VolumeService.volume <= 0 ? root.icon("volume")
                    : VolumeService.volume < 0.5 ? root.icon("volume-1")
                    : root.icon("volume-2"),
                mutedIcon: root.icon("volume-x")
            },
            {
                value: () => VolumeService.micVolume,
                percent: () => VolumeService.micVolume,
                muted: () => VolumeService.micMuted,
                set: value => {
                    if (VolumeService.micMuted)
                        VolumeService.setMicMuted(false)
                    VolumeService.setMicVolume(value)
                },
                step: Settings.volumeStep,
                toggleMute: () => VolumeService.toggleMicMuted(),
                icon: () => root.icon("mic"),
                mutedIcon: root.icon("mic-off")
            },
            {
                value: () => BrightnessService.internalBrightness,
                percent: () => BrightnessService.internalBrightness,
                muted: () => false,
                set: value => BrightnessService.setInternalBrightness(value),
                step: Settings.brightnessStep,
                toggleMute: null,
                icon: () => root.icon("sun"),
                mutedIcon: root.icon("sun")
            }
        ]

        if (BrightnessService.externalAvailable)
            list.push({
                value: () => BrightnessService.externalBrightness,
                percent: () => BrightnessService.externalBrightness,
                muted: () => false,
                set: value => BrightnessService.setExternalBrightness(value),
                step: Settings.brightnessStep,
                toggleMute: null,
                icon: () => root.icon("monitor"),
                mutedIcon: root.icon("monitor")
            })

        return list
    }

    function takeFocus(): void {
        root.keyboardUsed = false
        root.focusIndex = Math.min(root.focusIndex, root.rows.length - 1)
        BrightnessService.refreshAll()
        root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
            return

        const row = root.rows[root.focusIndex]
        let handled = true
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_H:
            row.set(Math.max(0, row.value() - row.step))
            break
        case Qt.Key_Right:
        case Qt.Key_L:
            row.set(Math.min(1, row.value() + row.step))
            break
        case Qt.Key_Up:
        case Qt.Key_K:
        case Qt.Key_Backtab:
            root.focusIndex = Math.max(0, root.focusIndex - 1)
            break
        case Qt.Key_Down:
        case Qt.Key_J:
        case Qt.Key_Tab:
            root.focusIndex = Math.min(root.rows.length - 1, root.focusIndex + 1)
            break
        case Qt.Key_Space:
        case Qt.Key_M:
            if (row.toggleMute)
                row.toggleMute()
            break
        default:
            handled = false
        }

        if (handled) {
            root.keyboardUsed = true
            event.accepted = true
        }
    }

    Column {
        anchors.fill: parent
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        spacing: Theme.soundRowSpacing

        Repeater {
            model: root.rows

            Column {
                id: soundRow
                required property var modelData
                required property int index

                width: parent.width
                spacing: 0

                Item {
                    id: rowItem
                    readonly property bool focused: root.keyboardUsed && root.activeFocus
                        && root.focusIndex === soundRow.index
                    width: parent.width
                    height: Theme.sliderIconHitSize

                    // Keyboard focus: the whole row is highlighted.
                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: -Theme.rowFocusInset
                        anchors.rightMargin: -Theme.rowFocusInset
                        radius: Theme.barButtonRadius
                        color: Theme.barButtonHoverColor
                        opacity: rowItem.focused ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: Theme.pressDuration }
                        }
                    }

                    SystemSlider {
                        anchors.left: parent.left
                        anchors.right: valueText.left
                        anchors.rightMargin: Theme.sliderValueSpacing * 2
                        anchors.verticalCenter: parent.verticalCenter
                        value: soundRow.modelData.value()
                        muted: soundRow.modelData.muted()
                        boostStart: soundRow.modelData.boost ?? 1
                        wheelStep: soundRow.modelData.step ?? 0.05
                        iconInteractive: soundRow.modelData.toggleMute !== null
                        iconSource: soundRow.modelData.icon()
                        mutedIconSource: soundRow.modelData.mutedIcon
                        iconColor: rowItem.focused ? Theme.primaryTextColor
                            : Theme.statusIconColor
                        onValueModified: value => {
                            root.focusIndex = soundRow.index
                            soundRow.modelData.set(value)
                        }
                        onMuteToggled: soundRow.modelData.toggleMute()
                    }

                    Text {
                        id: valueText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.sliderValueWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(soundRow.modelData.percent() * 100) + "%"
                        color: soundRow.modelData.muted()
                            ? Theme.secondaryTextColor : Theme.primaryTextColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.barTextFontSize
                        font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }
    }
}
