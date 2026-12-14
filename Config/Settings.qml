pragma Singleton

import QtQuick

QtObject {
    // Optional features
    readonly property bool enableApplicationLauncher: true
    readonly property bool enableClipboard: true
    readonly property bool enablePowerMenu: true
    readonly property bool enablePowerProfiles: true
    readonly property bool enableMediaPlayer: true
    readonly property bool enableWallpaperSwitcher: true
    readonly property bool enablePolkit: true
    readonly property bool enableExternalBrightness: true
    readonly property bool enableScreenshots: true
    // DIBAR is the notification daemon; turn off to keep another one.
    readonly property bool enableNotifications: true

    // Displays
    readonly property string internalMonitorName: "eDP-1"

    // Placement
    // Attach the island to the top edge instead of floating below it.
    readonly property bool attachedIsland: true
    // Round the four screen corners so the island reads as part of the screen.
    readonly property bool roundedScreenCorners: true

    // Interface
    readonly property real uiScale: 1.0
    readonly property string displayFontFamily: "Inter"
    readonly property string bodyFontFamily: "monospace"
    readonly property bool reduceMotion: false

    // Transient island feedback
    readonly property bool enableVolumeFeedback: true
    readonly property bool enableBrightnessFeedback: true
    readonly property bool enableWorkspaceFeedback: true

    // Application launcher
    readonly property var terminalCommand: ["ghostty", "-e"]

    // Screenshots are saved here and copied to the clipboard.
    readonly property string screenshotDirectory: "~/Pictures/Screenshots"

    // Wallpapers
    readonly property var wallpaperDirectories: ["~/nixos-config/wallpapers"]
    readonly property string wallpaperResize: "crop"
    readonly property string wallpaperTransition: "grow"
    readonly property real wallpaperTransitionDuration: 1.35
    readonly property int wallpaperTransitionFps: 60
    readonly property int wallpaperTransitionStep: 44
    readonly property string wallpaperTransitionBezier: ".45,0,.2,1"

    // System controls
    // The built-in lock (lock.qml). Turn it off to run lockCommand instead.
    readonly property bool useBuiltinLock: true
    readonly property var lockCommand: ["hyprlock"]
    readonly property real maximumVolume: 1.5
    readonly property real brightnessStep: 0.05
    // Volume change per scroll step over the island.
    readonly property real volumeStep: 0.05
    // Battery fraction at or below which the island shows the low-battery icon.
    readonly property real lowBatteryThreshold: 0.15
}
