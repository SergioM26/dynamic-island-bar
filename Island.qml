import Quickshell
import QtQuick
import Quickshell.Wayland
import Quickshell.Hyprland
import "Views"
import "Controllers"
import "Config"
import "Services"

Variants {
    model: Quickshell.screens

    Component {
        PanelWindow {
            id: island
            required property var modelData

            screen: modelData
            color: "transparent"

            // Under a fullscreen window the island at rest is unmapped, and
            // mapped again for anything it has to show. Hyprland stops asking
            // a covered surface for frames, and a layer change only applies
            // with a new frame, so a mapped island could never rise above
            // the fullscreen window. A newly mapped one starts on its layer.
            readonly property bool coveredByFullscreen:
                Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false
            readonly property bool showing: controller.currentView !== "idle"
                || controller.activeOverlay !== ""
                || controller.modalOpen
            visible: !coveredByFullscreen || showing || unmapDelay.running

            onShowingChanged: if (!showing) unmapDelay.restart()

            // Lets the island morph back to rest before it is unmapped.
            Timer {
                id: unmapDelay
                interval: Theme.morphDuration + Theme.contentTransitionDuration * 2
            }

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: modelData.height
            exclusiveZone: Theme.exclusiveZone
            WlrLayershell.layer: FocusService.resettingSurface
                && modelData.name === FocusService.hostMonitorName
                ? WlrLayer.Bottom
                : controller.modalOpen || controller.inputActive
                || controller.transientOverlayActive
                ? WlrLayer.Overlay
                : WlrLayer.Top
            WlrLayershell.keyboardFocus: controller.inputActive
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            // Keep awake: idle daemons honor this while the island is shown.
            IdleInhibitor {
                window: island
                enabled: KeepAwakeService.active
            }

            mask: Region {
                item: controller.modalOpen
                    ? modalScrim
                    : controller.dismissibleOverlay !== ""
                        ? dismissArea
                        : surface
            }

            // Non-modal overlays close on a click outside the island.
            MouseArea {
                id: dismissArea
                anchors.fill: parent
                z: 0
                enabled: controller.dismissibleOverlay !== ""
                visible: enabled

                onPressed: mouse => {
                    const point = mapToItem(surface, mouse.x, mouse.y)
                    const outside = point.x < 0 || point.y < 0
                        || point.x > surface.width || point.y > surface.height

                    if (outside)
                        controller.overlays[controller.dismissibleOverlay].close()
                }
            }

            Rectangle {
                id: modalScrim
                anchors.fill: parent
                z: 0
                color: Theme.modalScrimColor
                visible: opacity > 0
                opacity: controller.modalOpen ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.detailTransitionDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            IslandController {
                id: controller
                screenWidth: modelData.width
                screenHeight: modelData.height
                screenName: modelData.name
                primaryScreen: modelData === Quickshell.screens[0]
            }

            Component {
                id: idleView
                IdleView {}
            }

            Component {
                id: volumeView
                VolumeView {}
            }

            Component {
                id: brightnessView
                BrightnessView {}
            }

            Component {
                id: workspaceView
                WorkspaceView {}
            }

            Component {
                id: authenticationView
                AuthenticationView {}
            }

            Component {
                id: sessionView
                SessionView {}
            }

            Component {
                id: timerAlertView
                TimerAlertView {}
            }

            Component {
                id: lockingView
                LockingView {}
            }

            Component {
                id: appLauncherView
                AppLauncherView { host: controller.isHost("launcher") }
            }

            Component {
                id: clipboardView
                ClipboardView { host: controller.isHost("clipboard") }
            }

            Component {
                id: tabsView
                TabsView { host: controller.isHost("tabs") }
            }

            Component {
                id: wallpaperView
                WallpaperView { host: controller.isHost("wallpaper") }
            }

            IslandSurface {
                id: surface
                z: 1
                controller: controller
                idleComponent: idleView
                volumeComponent: volumeView
                brightnessComponent: brightnessView
                workspaceComponent: workspaceView
                // Keyed by the controller's overlay registry names.
                overlayComponents: ({
                    authentication: authenticationView,
                    session: sessionView,
                    timerAlert: timerAlertView,
                    locking: lockingView,
                    launcher: appLauncherView,
                    clipboard: clipboardView,
                    tabs: tabsView,
                    wallpaper: wallpaperView
                })
            }
        }
    }
}
