// StatusService.qml
pragma Singleton

import QtQuick
import Quickshell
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

    // "lowBattery", "muted", "powerSaver", "performance" or "".
    readonly property string state:
        batteryLow ? "lowBattery"
        : muted ? "muted"
        : profileShown && profile === PowerProfile.PowerSaver ? "powerSaver"
        : profileShown && profile === PowerProfile.Performance ? "performance"
        : ""

    readonly property bool mediaPlaying: Settings.enableMediaPlayer
        && Mpris.players.values.some(player => player.isPlaying)

    // "media" or "".
    readonly property string activity: mediaPlaying ? "media" : ""

    readonly property bool hasSideContent: state !== "" || activity !== ""
}
