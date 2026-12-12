pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../Config"

// The tabbed views: Media, Calendar, Sound, Wi-Fi, Bluetooth, Battery, and Timer share one
// panel with a numbered tab row. See docs/DESIGN.md, "Tabbed views".
Singleton {
    id: root

    // Order defines the number keys: 1 is the first tab.
    readonly property var tabs: [
        { id: "media", title: "Media", icon: "music" },
        { id: "calendar", title: "Calendar", icon: "calendar" },
        { id: "sound", title: "Sound & Display", icon: "sliders" },
        { id: "wifi", title: "Wi-Fi", icon: "wifi" },
        { id: "bluetooth", title: "Bluetooth", icon: "bluetooth" },
        { id: "battery", title: "Battery", icon: "battery-full" },
        { id: "timer", title: "Timer", icon: "timer" }
    ]

    property bool visible: false
    property string hostMonitorName: ""
    property string currentTab: "media"
    // The tab reopened by the shortcut; kept across closes.
    property string lastTab: "media"

    readonly property int currentIndex: indexOf(currentTab)
    readonly property var current: tabs[Math.max(0, currentIndex)]

    function indexOf(tab: string): int {
        return tabs.findIndex(entry => entry.id === tab)
    }

    function show(tab: string): void {
        const target = indexOf(tab) >= 0 ? tab : lastTab
        root.currentTab = target
        root.lastTab = target

        if (root.visible)
            return

        FocusService.capture()
        root.hostMonitorName = Hyprland.focusedMonitor?.name ?? ""
        root.visible = true
        FocusService.hold()
    }

    function close(): void {
        if (!root.visible)
            return

        root.visible = false
        FocusService.restoreDelayed()
    }

    function toggle(tab: string): void {
        if (root.visible && (tab === "" || tab === root.currentTab))
            root.close()
        else
            root.show(tab)
    }

    function select(tab: string): void {
        if (indexOf(tab) < 0)
            return

        root.currentTab = tab
        root.lastTab = tab
    }

    function selectIndex(index: int): void {
        if (index >= 0 && index < tabs.length)
            root.select(tabs[index].id)
    }

    function selectOffset(offset: int): void {
        root.selectIndex((currentIndex + offset + tabs.length) % tabs.length)
    }

    IpcHandler {
        target: "tabs"

        // An empty tab name reopens the last tab used.
        function open(tab: string): void { root.show(tab) }
        function toggle(tab: string): void { root.toggle(tab) }
        function close(): void { root.close() }
        // Toggles the panel on the last tab used, for a keyboard shortcut.
        function last(): void { root.toggle("") }
    }
}
