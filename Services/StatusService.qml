// StatusService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../Config"

// Decides what the island shows beside the clock at rest: one state on the
// left and one activity on the right, each the highest-priority item that is
// out of the ordinary. See docs/DESIGN.md, "Rest".
Singleton {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property bool batteryLow: (battery?.isLaptopBattery ?? false)
        && battery.state !== UPowerDeviceState.Charging
        && battery.state !== UPowerDeviceState.FullyCharged
        && battery.percentage <= Settings.lowBatteryThreshold

    readonly property bool muted: VolumeService.muted

    readonly property int profile: PowerProfiles.profile
    readonly property bool profileShown: Settings.enablePowerProfiles
        && profile !== PowerProfile.Balanced

    readonly property bool dnd: NotificationService.dnd

    // "lowBattery", "muted", "dnd", "powerSaver", "performance" or "".
    readonly property string state:
        batteryLow ? "lowBattery"
        : muted ? "muted"
        : dnd ? "dnd"
        : profileShown && profile === PowerProfile.PowerSaver ? "powerSaver"
        : profileShown && profile === PowerProfile.Performance ? "performance"
        : ""

    readonly property bool mediaPlaying: Settings.enableMediaPlayer
        && Mpris.players.values.some(player => player.isPlaying)

    readonly property bool timerShown: TimerService.active || TimerService.ringing

    // A window asked for attention and has not been visited.
    readonly property bool attentionShown: NotificationService.attention.length > 0

    // "attention", "timer", "media" or "". A window asking for attention
    // comes first, then a running timer.
    readonly property string activity: attentionShown ? "attention"
        : timerShown ? "timer" : mediaPlaying ? "media" : ""

    readonly property bool hasSideContent: state !== "" || activity !== ""

    // Hover bar details.
    readonly property bool batteryPresent: battery?.isLaptopBattery ?? false
    readonly property int batteryPercent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: batteryPresent
        && (battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.FullyCharged)

    readonly property var networkDevices: Networking.devices.values
    readonly property var wiredDevice: networkDevices.find(
        device => device.type === DeviceType.Wired && device.connected) ?? null
    readonly property var wifiDevice: networkDevices.find(
        device => device.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifiDevice?.networks.values.find(
        network => network.connected) ?? null
    // "wired", "wifi" or "none".
    readonly property string networkKind: wiredDevice ? "wired"
        : wifiNetwork ? "wifi" : "none"
    readonly property real wifiStrength: wifiNetwork?.signalStrength ?? 0

    readonly property var bluetoothDevice: Bluetooth.devices.values.find(
        device => device.connected) ?? null
    readonly property bool bluetoothAvailable: Bluetooth.defaultAdapter !== null
    readonly property bool bluetoothEnabled: Bluetooth.defaultAdapter?.enabled ?? false
}
