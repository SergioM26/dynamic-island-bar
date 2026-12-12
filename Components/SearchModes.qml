pragma ComponentBehavior: Bound

import QtQuick
import "../Config"
import "../Services"

// Apps · Clipboard · Wallpapers as icon buttons, styled like the tab row of
// the tabbed views. Each is reachable with the mouse from the hover bar's
// search icon; each view keeps its own shortcut for the keyboard.
Row {
    id: root

    // "apps", "clipboard", or "wallpapers".
    required property string current

    readonly property var modes: [
        { id: "apps", title: "Apps", icon: "layout-grid", enabled: Settings.enableApplicationLauncher,
          open: () => AppLauncherService.show() },
        { id: "clipboard", title: "Clipboard", icon: "clipboard", enabled: Settings.enableClipboard,
          open: () => ClipboardService.show() },
        { id: "wallpapers", title: "Wallpapers", icon: "image", enabled: Settings.enableWallpaperSwitcher,
          open: () => WallpaperService.show() }
    ].filter(mode => mode.enabled)
    readonly property string title: modes.find(mode => mode.id === current)?.title ?? ""

    spacing: Theme.tabButtonSpacing

    Repeater {
        model: root.modes

        MouseArea {
            id: mode
            required property var modelData
            readonly property bool active: modelData.id === root.current

            width: Theme.tabButtonSize
            height: Theme.tabButtonSize
            hoverEnabled: true
            cursorShape: active ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (!mode.active)
                    mode.modelData.open()
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.barButtonRadius
                color: Theme.barButtonHoverColor
                opacity: mode.active ? 1 : mode.containsMouse ? 0.6 : 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.contentTransitionDuration }
                }
            }

            ColorizedIcon {
                anchors.centerIn: parent
                width: Theme.tabIconSize
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/" + mode.modelData.icon + ".svg")
                color: mode.active ? Theme.accentColor
                    : mode.containsMouse ? Theme.primaryTextColor : Theme.statusIconColor
            }
        }
    }
}
