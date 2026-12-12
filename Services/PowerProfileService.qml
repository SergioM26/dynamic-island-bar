pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../Config"

// Power profile IPC. The profile is chosen in the Battery tab; the old
// "powerProfiles" menu commands open that tab, so existing shortcuts keep
// working, and set/get still change and read the profile from scripts.
Singleton {
    id: root

    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformanceProfile: PowerProfiles.hasPerformanceProfile

    function activate(profile: int): void {
        if (!Settings.enablePowerProfiles
                || (profile === PowerProfile.Performance && !root.hasPerformanceProfile))
            return

        PowerProfiles.profile = profile
    }

    function activateByName(profile: string): void {
        switch (profile) {
        case "power-saver":
            root.activate(PowerProfile.PowerSaver)
            break
        case "balanced":
            root.activate(PowerProfile.Balanced)
            break
        case "performance":
            root.activate(PowerProfile.Performance)
            break
        }
    }

    IpcHandler {
        target: "powerProfiles"

        function toggle(): void { TabsService.toggle("battery") }
        function open(): void { TabsService.show("battery") }
        function close(): void {
            if (TabsService.visible && TabsService.currentTab === "battery")
                TabsService.close()
        }
        function set(profile: string): void { root.activateByName(profile) }
        function get(): string { return PowerProfile.toString(root.profile) }
    }
}
