import QtQuick
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "../Controls"
import "../Config"
import "../Services"

// The island while hovered: workspaces on the left, the clock and date in the
// middle, and status icons on the right, each opening its own view.
// See docs/DESIGN.md, "Hover bar".
//
// The clock itself is not drawn here: the idle view owns a single clock and
// slides it into the gap reserved at clockX, so it never jumps or cross-fades.
// Groups take their natural width with equal gaps, so the bar stays balanced
// however many workspaces there are.
Item {
    id: bar

    property string screenName: ""
    // Width of the idle view's clock, reserved in the middle group.
    property real clockWidth: 0

    readonly property real clockX: content.x + center.x
    readonly property real barWidth: Theme.barPadding * 2
        + workspaces.implicitWidth + center.implicitWidth + status.implicitWidth
        + Theme.barGroupGap * 2

    readonly property var monitorWorkspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0
            && (workspace.monitor?.name ?? "") === bar.screenName)
        .sort((a, b) => a.id - b.id)

    function iconPath(name: string): url {
        return Qt.resolvedUrl("../Assets/Icons/status/" + name + ".svg")
    }

    readonly property string networkIcon:
        StatusService.networkKind === "wired" ? "ethernet-port"
        : StatusService.networkKind === "none" ? "wifi-off"
        : StatusService.wifiStrength >= 0.66 ? "wifi"
        : StatusService.wifiStrength >= 0.33 ? "wifi-high"
        : "wifi-low"

    readonly property string batteryIcon:
        StatusService.charging ? "battery-charging"
        : StatusService.batteryLow ? "battery-low"
        : StatusService.batteryPercent >= 60 ? "battery-full"
        : "battery-medium"

    readonly property string profileIcon: !StatusService.profileShown ? ""
        : StatusService.profile === PowerProfile.PowerSaver ? "leaf" : "zap"

    // Laid out at the final width and centered, so while the island grows the
    // groups stay put and the island's edges reveal them.
    Item {
        id: content
        width: bar.barWidth
        height: bar.height
        x: (bar.width - bar.barWidth) / 2

        Row {
            id: workspaces
            anchors.left: parent.left
            anchors.leftMargin: Theme.barPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            // Search: opens the launcher, which leads to the clipboard and
            // wallpapers too.
            BarButton {
                visible: Settings.enableApplicationLauncher
                anchors.verticalCenter: parent.verticalCenter
                icon: bar.iconPath("search")
                onActivated: AppLauncherService.show()
            }

            Item {
                width: 4 * Theme.uiScale
                height: 1
            }

            Repeater {
                model: bar.monitorWorkspaces

                MouseArea {
                    id: workspaceButton
                    required property var modelData
                    readonly property bool current: modelData.active

                    width: Theme.workspaceDotHitWidth
                        + (current ? Theme.workspaceActiveDotWidth - Theme.workspaceDotSize : 0)
                    height: Theme.barButtonHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WorkspaceService.focus(workspaceButton.modelData.id)

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.detailTransitionDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: workspaceButton.current
                            ? Theme.workspaceActiveDotWidth : Theme.workspaceDotSize
                        height: Theme.workspaceDotSize
                        radius: height / 2
                        color: workspaceButton.current ? Theme.accentColor
                            : workspaceButton.containsMouse ? Theme.primaryTextColor
                            : Theme.statusIconColor

                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.detailTransitionDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on color {
                            ColorAnimation { duration: Theme.detailTransitionDuration }
                        }
                    }
                }
            }
        }

        // The clock and date open the calendar.
        MouseArea {
            id: centerArea
            x: center.x - Theme.barButtonPadding
            width: center.width + Theme.barButtonPadding * 2
            height: Theme.barButtonHeight
            anchors.verticalCenter: parent.verticalCenter
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: TabsService.show("calendar")

            Rectangle {
                anchors.fill: parent
                radius: Theme.barButtonRadius
                color: Theme.barButtonHoverColor
                opacity: centerArea.containsMouse ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.pressDuration }
                }
            }
        }

        Row {
            id: center
            x: Theme.barPadding + workspaces.implicitWidth + Theme.barGroupGap
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8 * Theme.uiScale

            Item {
                width: bar.clockWidth
                height: 1
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 1 * Theme.uiScale
                text: TimeService.now.toLocaleDateString(TimeService.locale, "ddd d MMM")
                color: Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize
                font.weight: Font.Medium
            }
        }

        Row {
            id: status
            anchors.right: parent.right
            anchors.rightMargin: Theme.barPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            BarButton {
                // The same moving bars as the resting island, so music
                // playing reads the same in both. Paused, they stay still
                // and gray, so Media is still one click away.
                visible: Settings.enableMediaPlayer && MediaService.playerCount > 0
                mediaBars: true
                barsMoving: StatusService.mediaPlaying
                color: StatusService.mediaPlaying ? Theme.accentColor : Theme.statusIconColor
                onActivated: MediaService.show()
            }

            BarButton {
                // The speaker shows the level, like Wi-Fi shows the signal.
                icon: bar.iconPath(VolumeService.muted ? "volume-x"
                    : VolumeService.volume <= 0 ? "volume"
                    : VolumeService.volume < 0.5 ? "volume-1" : "volume-2")
                color: VolumeService.muted ? Theme.accentColor : Theme.statusIconColor
                onActivated: TabsService.show("sound")
                onRightClicked: VolumeService.toggleMuted()
            }

            BarButton {
                icon: bar.iconPath(bar.networkIcon)
                color: StatusService.networkKind === "none"
                    ? Theme.disabledIconColor : Theme.statusIconColor
                onActivated: TabsService.show("wifi")
            }

            // Always shown, like Wi-Fi: off, on, or connected.
            BarButton {
                visible: StatusService.bluetoothAvailable
                icon: bar.iconPath(!StatusService.bluetoothEnabled ? "bluetooth-off"
                    : StatusService.bluetoothDevice ? "bluetooth-connected" : "bluetooth")
                color: StatusService.bluetoothEnabled
                    ? Theme.statusIconColor : Theme.disabledIconColor
                onActivated: TabsService.show("bluetooth")
            }

            BarButton {
                visible: KeepAwakeService.active
                icon: bar.iconPath("coffee")
                color: Theme.accentColor
                onActivated: TabsService.show("battery")
            }

            BarButton {
                visible: StatusService.batteryPresent
                icon: bar.iconPath(bar.batteryIcon)
                text: StatusService.batteryPercent + "%"
                color: StatusService.batteryLow ? Theme.alertColor : Theme.statusIconColor
                secondaryIcon: bar.profileIcon !== "" ? bar.iconPath(bar.profileIcon) : ""
                onActivated: TabsService.show("battery")
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 14 * Theme.uiScale
                color: Theme.barSeparatorColor
            }

            BarButton {
                icon: bar.iconPath("power")
                onActivated: PowerMenuService.showMenu()
            }
        }
    }
}
