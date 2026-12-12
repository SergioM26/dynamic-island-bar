pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"
import "../Services"

// Sound & Display tab: the current audio output as the hero (name, kind,
// volume), a choice of outputs when there are several, then the sliders for
// output volume, microphone, and brightness for each monitor.
// Clicking a speaker or microphone icon mutes it. Keyboard: Up/Down, Tab, or
// j/k move between rows, Left/Right or h/l adjust, Space or M mutes the
// focused row, which is highlighted once the keyboard is used. The output
// chooser is the row above the volume (focusIndex -1): h/l there switch the
// output; o switches to the next output from any row.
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
        root.focusIndex = Math.max(root.firstIndex, Math.min(root.focusIndex, root.rows.length - 1))
        BrightnessService.refreshAll()
        root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
            return

        const onChooser = root.focusIndex < 0
        const row = onChooser ? null : root.rows[root.focusIndex]
        let handled = true
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_H:
            if (onChooser)
                VolumeService.selectOutputOffset(-1)
            else
                row.set(Math.max(0, row.value() - row.step))
            break
        case Qt.Key_Right:
        case Qt.Key_L:
            if (onChooser)
                VolumeService.selectOutputOffset(1)
            else
                row.set(Math.min(1, row.value() + row.step))
            break
        case Qt.Key_Up:
        case Qt.Key_K:
        case Qt.Key_Backtab:
            root.focusIndex = Math.max(root.firstIndex, root.focusIndex - 1)
            break
        case Qt.Key_Down:
        case Qt.Key_J:
        case Qt.Key_Tab:
            root.focusIndex = Math.min(root.rows.length - 1, root.focusIndex + 1)
            break
        case Qt.Key_Space:
        case Qt.Key_M:
            if (row?.toggleMute)
                row.toggleMute()
            break
        case Qt.Key_O:
            VolumeService.selectOutputOffset(1)
            break
        default:
            handled = false
        }

        if (handled) {
            root.keyboardUsed = true
            event.accepted = true
        }
    }

    readonly property var output: VolumeService.defaultSink
    readonly property bool chooserShown: VolumeService.outputIds.length > 1
    // The chooser takes index -1 while it is shown.
    readonly property int firstIndex: chooserShown ? -1 : 0
    readonly property bool chooserFocused: root.keyboardUsed && root.activeFocus
        && root.focusIndex < 0
    onFirstIndexChanged: root.focusIndex = Math.max(root.firstIndex, root.focusIndex)

    // The current output: icon badge, name and kind, and the volume.
    Item {
        id: hero
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        anchors.top: parent.top
        anchors.topMargin: Theme.soundCardPadding
        height: Theme.soundHeroHeight

        Rectangle {
            id: badge
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.soundBadgeSize
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.accentColor, 0.16)

            ColorizedIcon {
                anchors.centerIn: parent
                width: Theme.barIconSize + 2 * Theme.uiScale
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/"
                    + VolumeService.outputIcon(root.output) + ".svg")
                color: Theme.accentColor
            }
        }

        Column {
            anchors.left: badge.right
            anchors.leftMargin: 12 * Theme.uiScale
            anchors.right: volumeText.left
            anchors.rightMargin: 12 * Theme.uiScale
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1 * Theme.uiScale

            Text {
                width: parent.width
                text: VolumeService.outputName(root.output) || "No output"
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabTitleFontSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: root.output ? VolumeService.outputDetail(root.output) : ""
                color: Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabCaptionFontSize
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        Text {
            id: volumeText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: VolumeService.muted ? "Muted" : Math.round(VolumeService.volume * 100) + "%"
            color: VolumeService.muted ? Theme.secondaryTextColor
                // Red only past 100% as shown: the volume can sit a hair above 1.
                : Math.round(VolumeService.volume * 100) > 100 ? Theme.alertColor
                : Theme.primaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: VolumeService.muted ? Theme.tabTitleFontSize : Theme.soundHeroFontSize
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }

    // One button per output; the current one in the accent color.
    Row {
        id: chooser
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        anchors.top: hero.bottom
        anchors.topMargin: Theme.soundSectionSpacing
        height: root.chooserShown ? Theme.soundOutputHeight : 0
        visible: root.chooserShown
        spacing: Theme.timerChipSpacing

        // Keyboard focus: a highlight around the whole chooser.
        Rectangle {
            parent: chooser.parent
            x: chooser.x - Theme.rowFocusInset / 2
            y: chooser.y - Theme.rowFocusInset / 2
            z: -0.5
            width: chooser.width + Theme.rowFocusInset
            height: chooser.height + Theme.rowFocusInset
            radius: height / 2
            color: Theme.barButtonHoverColor
            visible: root.chooserShown
            opacity: root.chooserFocused ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.pressDuration }
            }
        }

        Repeater {
            model: VolumeService.outputIds

            MouseArea {
                id: outputButton
                required property int modelData
                readonly property var node: VolumeService.outputFor(outputButton.modelData)
                readonly property bool current: (root.output?.id ?? -1) === outputButton.modelData

                width: (chooser.width - chooser.spacing * (VolumeService.outputIds.length - 1))
                    / VolumeService.outputIds.length
                height: Theme.soundOutputHeight
                hoverEnabled: true
                cursorShape: outputButton.current ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: VolumeService.setOutput(outputButton.modelData)

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: outputButton.current ? Theme.segmentSelectionColor
                        : outputButton.containsMouse ? Theme.barButtonHoverColor
                        : Theme.segmentTrackColor
                }

                Row {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 16 * Theme.uiScale)
                    spacing: 6 * Theme.uiScale

                    ColorizedIcon {
                        id: outputIcon
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.barIconSize - 1 * Theme.uiScale
                        height: width
                        source: Qt.resolvedUrl("../Assets/Icons/status/"
                            + VolumeService.outputIcon(outputButton.node) + ".svg")
                        color: outputButton.current ? Theme.accentColor : Theme.statusIconColor
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth,
                            outputButton.width - 16 * Theme.uiScale - outputIcon.width - 6 * Theme.uiScale)
                        text: VolumeService.outputName(outputButton.node)
                        color: outputButton.current ? Theme.primaryTextColor : Theme.secondaryTextColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.tabCaptionFontSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // Sound: the output, its chooser, volume and microphone, in one block,
    // so choosing an output reads as a sound setting only.
    Rectangle {
        id: soundCard
        z: -1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tabsHorizontalPadding - Theme.soundCardPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding - Theme.soundCardPadding
        anchors.top: parent.top
        height: soundRows.y + soundRows.height + Theme.soundCardPadding
        radius: Theme.soundCardRadius
        color: Theme.soundCardColor
    }

    Column {
        id: soundRows
        property int indexOffset: 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: chooser.bottom
        // The chooser's own top margin already separates it when hidden.
        anchors.topMargin: root.chooserShown ? Theme.soundSectionSpacing : 0
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        spacing: Theme.soundRowSpacing

        Repeater {
            model: root.rows.slice(0, 2)
            delegate: rowDelegate
        }
    }

    // Display: brightness for each screen.
    Text {
        id: displayTitle
        anchors.left: parent.left
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.top: soundCard.bottom
        anchors.topMargin: Theme.soundSectionSpacing
        height: Theme.soundCaptionHeight
        verticalAlignment: Text.AlignVCenter
        text: "Display"
        color: Theme.secondaryTextColor
        font.family: Theme.displayFontFamily
        font.pixelSize: Theme.tabCaptionFontSize
        font.weight: Font.DemiBold
    }

    Column {
        property int indexOffset: 2
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: displayTitle.bottom
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        spacing: Theme.soundRowSpacing

        Repeater {
            model: root.rows.slice(2)
            delegate: rowDelegate
        }
    }

    Component {
        id: rowDelegate

        Column {
            id: soundRow
            required property var modelData
            required property int index
            // Index in root.rows: the section's offset plus the position.
            readonly property int rowIndex: index + (parent?.indexOffset ?? 0)

            width: parent.width
            spacing: 0

            Item {
                id: rowItem
                readonly property bool focused: root.keyboardUsed && root.activeFocus
                    && root.focusIndex === soundRow.rowIndex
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
                        root.focusIndex = soundRow.rowIndex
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
