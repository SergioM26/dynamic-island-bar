pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../Components"
import "../Config"
import "../Services"

// One monitor's lock screen: the wallpaper blurred and dimmed, the island at
// the top as a padlock, the clock and the password field in the middle, and
// the music, power buttons, and battery along the bottom edge.
Item {
    id: root

    required property var context
    property string screenName: ""

    // False for a moment at start so everything fades and morphs in.
    property bool entered: false
    readonly property bool veiled: entered && !context.unlocking
    readonly property bool typing: field.activeFocus && context.password.length > 0

    Component.onCompleted: {
        if (root.context.instant)
            root.entered = true
        else
            Qt.callLater(() => root.entered = true)
    }

    function icon(path: string): url {
        return Qt.resolvedUrl("../Assets/Icons/" + path + ".svg")
    }

    // Wallpaper: sharp underneath, so unlocking clears the blur to the desktop.
    Image {
        id: wallpaper
        anchors.fill: parent
        source: root.context.wallpaperFor(root.screenName)
            ? "file://" + root.context.wallpaperFor(root.screenName) : ""
        fillMode: Image.PreserveAspectCrop
        // Loaded before the first frame: the lock is only engaged once the
        // wallpaper path is known, and its first frame must be complete.
        asynchronous: false
        sourceSize: Qt.size(root.width, root.height)
    }

    Item {
        anchors.fill: parent
        opacity: root.veiled ? 1 : 0

        Behavior on opacity {
            enabled: !root.context.instant || root.context.unlocking
            NumberAnimation { duration: Theme.lockFadeDuration; easing.type: Easing.InOutQuad }
        }

        // The blur is rendered once, at a quarter of the screen's size, and
        // frozen into a texture that is stretched over the screen. Blurring
        // the full wallpaper live redid the whole effect on every frame
        // anything moved (the music bars, the padlock), on every monitor.
        Item {
            id: blurSource
            width: Math.ceil(root.width / 4)
            height: Math.ceil(root.height / 4)

            Image {
                id: smallWallpaper
                anchors.fill: parent
                source: wallpaper.source
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                sourceSize: Qt.size(blurSource.width, blurSource.height)
                visible: false
                onStatusChanged: if (status === Image.Ready) freezeTimer.restart()
                Component.onCompleted: if (status === Image.Ready) freezeTimer.restart()
            }

            MultiEffect {
                anchors.fill: parent
                source: smallWallpaper
                autoPaddingEnabled: false
                blurEnabled: true
                blur: Theme.lockBlur
                blurMax: 40
            }
        }

        ShaderEffectSource {
            id: frozenBlur
            anchors.fill: parent
            sourceItem: blurSource
            hideSource: true
            live: false
            smooth: true
        }

        // A few captures right after loading, so the effect has rendered.
        Timer {
            id: freezeTimer
            property int count: 0
            interval: 40
            repeat: true
            onTriggered: {
                frozenBlur.scheduleUpdate()
                if (++count >= 3) {
                    stop()
                    count = 0
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: Theme.lockDim
        }
    }

    // Everything but the island fades in and out with the veil.
    Item {
        id: content
        anchors.fill: parent
        opacity: root.veiled ? 1 : 0
        scale: root.veiled ? 1 : 1.03

        Behavior on opacity {
            enabled: !root.context.instant || root.context.unlocking
            NumberAnimation { duration: Theme.lockFadeDuration; easing.type: Easing.InOutQuad }
        }
        Behavior on scale {
            enabled: !root.context.instant || root.context.unlocking
            NumberAnimation { duration: Theme.lockFadeDuration; easing.type: Easing.OutCubic }
        }

        Column {
            id: clockColumn
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * Theme.lockClockTop
            spacing: 4 * Theme.uiScale

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeService.time
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.lockClockFontSize
                font.weight: Font.DemiBold
                font.letterSpacing: -4 * Theme.uiScale
                font.features: { "tnum": 1 }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: TimeService.locale.toString(TimeService.now, "dddd d MMMM")
                color: Qt.rgba(1, 1, 1, 0.78)
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.lockDateFontSize
                font.weight: Font.Medium
            }
        }

        // Password field.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: clockColumn.bottom
            anchors.topMargin: 44 * Theme.uiScale
            spacing: 12 * Theme.uiScale

            Rectangle {
                id: fieldBox
                width: Theme.lockFieldWidth
                height: Theme.lockFieldHeight
                radius: height / 2
                color: Theme.lockGlassColor
                border.width: 1.5 * Theme.uiScale
                border.color: root.context.failed ? Theme.alertColor
                    : field.activeFocus ? Theme.accentColor : Theme.lockFieldIdleBorder
                transform: Translate { id: shake }

                Behavior on border.color {
                    ColorAnimation { duration: Theme.colorTransitionDuration }
                }

                SequentialAnimation {
                    id: shakeAnimation
                    NumberAnimation { target: shake; property: "x"; to: -10 * Theme.uiScale; duration: 60 }
                    NumberAnimation { target: shake; property: "x"; to: 8 * Theme.uiScale; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: -5 * Theme.uiScale; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: 0; duration: 80 }
                }

                Connections {
                    target: root.context
                    function onFailuresChanged() { shakeAnimation.restart() }
                    function onPasswordChanged() {
                        if (field.text !== root.context.password)
                            field.text = root.context.password
                    }
                }

                TextInput {
                    id: field
                    anchors.left: parent.left
                    anchors.right: revealButton.left
                    anchors.leftMargin: 22 * Theme.uiScale
                    anchors.rightMargin: 6 * Theme.uiScale
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    enabled: !root.context.busy && !root.context.unlocking
                    echoMode: revealButton.revealed ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    color: Theme.primaryTextColor
                    selectionColor: Theme.accentColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockFieldFontSize
                    font.letterSpacing: revealButton.revealed ? 0 : 2 * Theme.uiScale
                    clip: true

                    onTextEdited: root.context.edit(text)
                    onAccepted: root.context.submit()

                    Keys.onPressed: event => {
                        root.context.refreshCapsLock()
                        if (event.key === Qt.Key_Escape) {
                            root.context.clear()
                            event.accepted = true
                        }
                    }
                    Keys.onReleased: root.context.refreshCapsLock()

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text.length === 0
                        text: root.context.busy ? "Checking…" : "Enter password"
                        color: Theme.secondaryTextColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.lockFieldFontSize
                    }
                }

                MouseArea {
                    id: revealButton
                    property bool revealed: false
                    anchors.right: parent.right
                    anchors.rightMargin: 8 * Theme.uiScale
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36 * Theme.uiScale
                    height: width
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        revealed = !revealed
                        field.forceActiveFocus()
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: 18 * Theme.uiScale
                        height: width
                        source: root.icon(revealButton.revealed ? "status/eye-off" : "status/eye")
                        color: Theme.secondaryTextColor
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: font.pixelSize * 1.3
                text: root.context.failed ? "Wrong password. Try again."
                    : root.context.capsLock ? "Caps Lock is on" : ""
                color: root.context.failed ? Theme.alertColor : Theme.accentColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.lockMessageFontSize
                font.weight: Font.DemiBold
            }
        }

        // Music: only while a player exists.
        Rectangle {
            id: mediaPill
            readonly property var player: root.context.player
            readonly property string artist: player?.trackArtist ?? ""

            visible: player !== null
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Theme.lockEdgeMargin
            width: Math.min(Theme.lockPillMaxWidth, mediaRow.implicitWidth + 24 * Theme.uiScale)
            height: Theme.lockPillHeight
            radius: height / 2
            color: Theme.lockGlassColor

            Row {
                id: mediaRow
                anchors.left: parent.left
                anchors.leftMargin: 18 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12 * Theme.uiScale

                MediaBars {
                    anchors.verticalCenter: parent.verticalCenter
                    running: mediaPill.player?.isPlaying ?? false
                    color: running ? Theme.accentColor : Theme.statusIconColor
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, Theme.lockPillMaxWidth - 120 * Theme.uiScale)
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    text: "<b>" + (mediaPill.player?.trackTitle ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b>"
                        + (mediaPill.artist ? "<font color=\"" + Theme.secondaryTextColor + "\"> · "
                            + mediaPill.artist.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</font>" : "")
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockPillFontSize
                }

                MouseArea {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36 * Theme.uiScale
                    height: width
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mediaPill.player?.togglePlaying()

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Qt.rgba(1, 1, 1, parent.containsMouse ? 0.2 : 0.12)
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: 16 * Theme.uiScale
                        height: width
                        source: root.icon(mediaPill.player?.isPlaying ? "lucide/pause" : "lucide/play")
                        color: Theme.primaryTextColor
                    }
                }
            }
        }

        // Suspend, Restart, Power off. The last two ask to be pressed twice.
        Row {
            id: powerRow
            property string armed: ""

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.lockEdgeMargin
            spacing: 28 * Theme.uiScale

            Timer {
                id: disarmTimer
                interval: 3000
                onTriggered: powerRow.armed = ""
            }

            Repeater {
                model: [
                    { id: "suspend", label: "Suspend", icon: "lucide/circle-pause",
                      command: ["systemctl", "suspend"], confirm: false },
                    { id: "restart", label: "Restart", icon: "lucide/rotate-ccw",
                      command: ["systemctl", "reboot"], confirm: true },
                    { id: "power", label: "Power off", icon: "lucide/power",
                      command: ["systemctl", "poweroff"], confirm: true }
                ]

                Column {
                    id: powerButton
                    required property var modelData
                    readonly property bool armed: powerRow.armed === modelData.id

                    width: 84 * Theme.uiScale
                    spacing: 8 * Theme.uiScale

                    MouseArea {
                        id: powerArea
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Theme.lockButtonSize
                        height: width
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (powerButton.modelData.confirm && !powerButton.armed) {
                                powerRow.armed = powerButton.modelData.id
                                disarmTimer.restart()
                                return
                            }
                            powerRow.armed = ""
                            root.context.run(powerButton.modelData.command)
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: powerButton.armed ? Theme.alertColor
                                : powerArea.containsMouse ? Qt.rgba(0.2, 0.2, 0.2, 0.7) : Theme.lockGlassColor

                            Behavior on color {
                                ColorAnimation { duration: Theme.colorTransitionDuration }
                            }
                        }

                        ColorizedIcon {
                            anchors.centerIn: parent
                            width: 22 * Theme.uiScale
                            height: width
                            source: root.icon(powerButton.modelData.icon)
                            color: Theme.primaryTextColor
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: powerButton.armed ? "Press again" : powerButton.modelData.label
                        color: powerButton.armed ? Theme.alertColor : Qt.rgba(1, 1, 1, 0.8)
                        font.family: Theme.displayFontFamily
                        font.pixelSize: 13 * Theme.uiScale
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // Battery: charge and time left, on laptops.
        Rectangle {
            id: batteryPill
            readonly property var battery: UPower.displayDevice
            readonly property bool charging: battery.state === UPowerDeviceState.Charging
            readonly property bool full: battery.state === UPowerDeviceState.FullyCharged
            readonly property real seconds: charging ? battery.timeToFull : battery.timeToEmpty
            readonly property string detail: full ? "Fully charged"
                : seconds > 0 ? Math.floor(seconds / 3600) + " h " + Math.round(seconds % 3600 / 60)
                    + " min" + (charging ? " to full" : " left")
                : ""

            visible: battery.isLaptopBattery
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.lockEdgeMargin
            width: batteryRow.implicitWidth + 36 * Theme.uiScale
            height: Theme.lockPillHeight
            radius: height / 2
            color: Theme.lockGlassColor

            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 10 * Theme.uiScale

                ColorizedIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22 * Theme.uiScale
                    height: width
                    source: root.icon(batteryPill.charging ? "status/battery-charging"
                        : batteryPill.battery.percentage > 0.8 ? "status/battery-full"
                        : batteryPill.battery.percentage > 0.3 ? "status/battery-medium"
                        : "status/battery-low")
                    color: batteryPill.battery.percentage <= Settings.lowBatteryThreshold
                        && !batteryPill.charging ? Theme.alertColor : Theme.primaryTextColor
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(batteryPill.battery.percentage * 100) + "%"
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockPillFontSize
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text.length > 0
                    text: batteryPill.detail
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.lockPillFontSize
                    font.weight: Font.Medium
                }
            }
        }
    }

    // The island, now a padlock: gray at rest, amber while typing, red after a
    // wrong password. On unlock it opens and widens back into the clock.
    Item {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.islandTopMargin
        // Starts as the padlock DIBAR's island became; widens back into the
        // clock on unlock.
        width: root.context.unlocking ? Theme.idleWidth : Theme.lockPadlockWidth
        height: Theme.idleHeight

        Behavior on width {
            SpringAnimation {
                spring: Theme.morphSpring
                damping: Theme.morphDamping
                epsilon: Theme.morphEpsilon
            }
        }

        IslandForm {
            anchors.fill: parent
            attached: Settings.attachedIsland
            borderWidth: 0
        }

        Padlock {
            anchors.centerIn: parent
            width: Theme.lockPadlockSize
            height: width
            open: root.context.unlocking
            color: root.context.unlocking || root.typing ? Theme.accentColor
                : root.context.failed ? Theme.alertColor : "#d0d0d0"
        }
    }
}
