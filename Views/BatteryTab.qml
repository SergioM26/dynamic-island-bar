pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower
import "../Components"
import "../Config"
import "../Controls"
import "../Services"

// Battery tab: charge and time remaining, the power profile, and keep awake.
// Keyboard: Left/Right or h/l change the profile, Up/Down, Tab, or j/k move
// between the profile and keep awake, Space or Enter toggles keep awake.
FocusScope {
    id: root

    // 0: profile selector, 1: keep awake.
    property int focusIndex: 0
    // Focus rings appear only after the keyboard is used.
    property bool keyboardUsed: false

    readonly property var battery: StatusService.battery
    readonly property var profiles: {
        const list = [
            { profile: PowerProfile.PowerSaver, label: "Saver",
              icon: Qt.resolvedUrl("../Assets/Icons/status/leaf.svg") },
            { profile: PowerProfile.Balanced, label: "Balanced",
              icon: Qt.resolvedUrl("../Assets/Icons/status/gauge.svg") }
        ]
        if (PowerProfiles.hasPerformanceProfile)
            list.push({ profile: PowerProfile.Performance, label: "Performance",
                        icon: Qt.resolvedUrl("../Assets/Icons/status/zap.svg") })
        return list
    }
    readonly property int profileIndex:
        profiles.findIndex(entry => entry.profile === PowerProfiles.profile)

    function setProfileIndex(index: int): void {
        if (!Settings.enablePowerProfiles || index < 0 || index >= profiles.length)
            return
        PowerProfiles.profile = profiles[index].profile
    }

    function duration(seconds: real): string {
        const minutes = Math.round(seconds / 60)
        const hours = Math.floor(minutes / 60)
        const rest = minutes % 60
        return hours > 0 ? hours + " h " + rest + " min" : rest + " min"
    }

    readonly property string chargeDetail: {
        if (!StatusService.batteryPresent)
            return "No battery"

        switch (battery.state) {
        case UPowerDeviceState.FullyCharged:
            return "Fully charged"
        case UPowerDeviceState.Charging:
            return battery.timeToFull > 0
                ? "Charging · " + duration(battery.timeToFull) + " to full"
                : "Charging"
        case UPowerDeviceState.PendingCharge:
            return "Plugged in, not charging"
        default:
            return battery.timeToEmpty > 0
                ? duration(battery.timeToEmpty) + " left"
                : "On battery"
        }
    }

    function takeFocus(): void {
        root.keyboardUsed = false
        root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
            return

        let handled = true
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_H:
            if (root.focusIndex === 0) root.setProfileIndex(root.profileIndex - 1)
            break
        case Qt.Key_Right:
        case Qt.Key_L:
            if (root.focusIndex === 0) root.setProfileIndex(root.profileIndex + 1)
            break
        case Qt.Key_Up:
        case Qt.Key_K:
        case Qt.Key_Backtab:
            root.focusIndex = Math.max(0, root.focusIndex - 1)
            break
        case Qt.Key_Down:
        case Qt.Key_J:
        case Qt.Key_Tab:
            root.focusIndex = Math.min(2, root.focusIndex + 1)
            break
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.focusIndex === 1) KeepAwakeService.toggle()
            else if (root.focusIndex === 2) NotificationService.setDnd(!NotificationService.dnd)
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
        spacing: Theme.tabSectionSpacing

        // Charge
        Row {
            spacing: 10 * Theme.uiScale

            Text {
                anchors.baseline: detail.baseline
                text: StatusService.batteryPresent ? StatusService.batteryPercent + "%" : "—"
                color: StatusService.batteryLow ? Theme.alertColor : Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.batteryPercentFontSize
                font.weight: Font.DemiBold
                font.letterSpacing: -0.4 * Theme.uiScale
                font.features: { "tnum": 1 }
            }

            Text {
                id: detail
                y: Theme.batteryPercentFontSize * 0.42
                text: root.chargeDetail
                color: Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize
                font.weight: Font.Medium
            }
        }

        SegmentedControl {
            width: parent.width
            visible: Settings.enablePowerProfiles
            options: root.profiles
            currentIndex: root.profileIndex
            focusRing: root.keyboardUsed && root.activeFocus && root.focusIndex === 0
            onSelected: index => {
                root.focusIndex = 0
                root.setProfileIndex(index)
            }
        }

        // Keep awake
        Item {
            width: parent.width
            height: Theme.settingRowHeight

            ColorizedIcon {
                id: keepAwakeIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.barIconSize
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/coffee.svg")
                color: KeepAwakeService.active ? Theme.accentColor : Theme.statusIconColor
            }

            Column {
                anchors.left: keepAwakeIcon.right
                anchors.leftMargin: 10 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    text: "Keep awake"
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabTitleFontSize
                    font.weight: Font.Medium
                }

                Text {
                    text: "No dimming, lock, or suspend until turned off"
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                }
            }

            ToggleSwitch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: KeepAwakeService.active
                focusRing: root.keyboardUsed && root.activeFocus && root.focusIndex === 1
                onToggled: {
                    root.focusIndex = 1
                    KeepAwakeService.toggle()
                }
            }
        }

        // Do not disturb
        Item {
            width: parent.width
            height: Theme.settingRowHeight

            ColorizedIcon {
                id: dndIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.barIconSize
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/moon.svg")
                color: NotificationService.dnd ? Theme.accentColor : Theme.statusIconColor
            }

            Column {
                anchors.left: dndIcon.right
                anchors.leftMargin: 10 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    text: "Do not disturb"
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabTitleFontSize
                    font.weight: Font.Medium
                }

                Text {
                    text: NotificationService.dnd && NotificationService.missed > 0
                        ? NotificationService.missed + (NotificationService.missed === 1
                            ? " notification held back" : " notifications held back")
                        : "Notifications wait; urgent ones still show"
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                }
            }

            ToggleSwitch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: NotificationService.dnd
                focusRing: root.keyboardUsed && root.activeFocus && root.focusIndex === 2
                onToggled: {
                    root.focusIndex = 2
                    NotificationService.setDnd(!NotificationService.dnd)
                }
            }
        }
    }
}
