import Quickshell
import QtQuick
import Quickshell.Wayland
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
                : PolkitService.active || PowerMenuService.visible
                || PowerProfileMenuService.visible || AppLauncherService.visible
                || ClipboardService.visible || WallpaperService.visible
                || controller.transientOverlayActive
                || controller.mediaActive
                ? WlrLayer.Overlay
                : WlrLayer.Top
            WlrLayershell.keyboardFocus: controller.inputActive
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            mask: Region {
                item: PolkitService.active || PowerMenuService.visible
                    || PowerProfileMenuService.visible || AppLauncherService.visible
                    || ClipboardService.visible
                    ? modalScrim
                    : MediaService.visible && controller.mediaHost
                        ? mediaDismissArea
                    : WallpaperService.visible && controller.wallpaperHost
                        ? wallpaperDismissArea
                    : surface
            }

            MouseArea {
                id: wallpaperDismissArea
                anchors.fill: parent
                z: 0
                enabled: WallpaperService.visible && controller.wallpaperHost
                visible: enabled

                onPressed: mouse => {
                    const point = mapToItem(surface, mouse.x, mouse.y)
                    const outside = point.x < 0 || point.y < 0
                        || point.x > surface.width || point.y > surface.height

                    if (outside)
                        WallpaperService.close()
                }
            }

            MouseArea {
                id: mediaDismissArea
                anchors.fill: parent
                z: 0
                enabled: MediaService.visible && controller.mediaHost
                visible: enabled

                onPressed: mouse => {
                    const point = mapToItem(surface, mouse.x, mouse.y)
                    const outside = point.x < 0 || point.y < 0
                        || point.x > surface.width || point.y > surface.height

                    if (outside)
                        MediaService.close()
                }
            }

            Rectangle {
                id: modalScrim
                anchors.fill: parent
                z: 0
                color: Theme.modalScrimColor
                visible: opacity > 0
                opacity: PolkitService.active || PowerMenuService.visible
                    || PowerProfileMenuService.visible || AppLauncherService.visible
                    || ClipboardService.visible ? 1 : 0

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
                authenticationHost: PolkitService.hostMonitorName.length > 0
                    ? modelData.name === PolkitService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                sessionHost: PowerMenuService.hostMonitorName.length > 0
                    ? modelData.name === PowerMenuService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                brightnessHost: modelData.name === BrightnessService.activeMonitorName
                workspaceHost: modelData.name === WorkspaceService.monitorName
                powerProfileHost: PowerProfileMenuService.hostMonitorName.length > 0
                    ? modelData.name === PowerProfileMenuService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                launcherHost: AppLauncherService.hostMonitorName.length > 0
                    ? modelData.name === AppLauncherService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                clipboardHost: ClipboardService.hostMonitorName.length > 0
                    ? modelData.name === ClipboardService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                mediaHost: MediaService.hostMonitorName.length > 0
                    ? modelData.name === MediaService.hostMonitorName
                    : modelData === Quickshell.screens[0]
                wallpaperHost: WallpaperService.hostMonitorName.length > 0
                    ? modelData.name === WallpaperService.hostMonitorName
                    : modelData === Quickshell.screens[0]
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
                id: powerProfileView
                PowerProfileView {}
            }

            Component {
                id: appLauncherView
                AppLauncherView { host: controller.launcherHost }
            }

            Component {
                id: clipboardView
                ClipboardView { host: controller.clipboardHost }
            }

            Component {
                id: mediaView
                MediaView { host: controller.mediaHost }
            }

            Component {
                id: wallpaperView
                WallpaperView { host: controller.wallpaperHost }
            }

            IslandSurface {
                id: surface
                z: 1
                controller: controller
                idleComponent: idleView
                volumeComponent: volumeView
                brightnessComponent: brightnessView
                workspaceComponent: workspaceView
                authenticationComponent: authenticationView
                sessionComponent: sessionView
                powerProfileComponent: powerProfileView
                appLauncherComponent: appLauncherView
                clipboardComponent: clipboardView
                mediaComponent: mediaView
                wallpaperComponent: wallpaperView
            }
        }
    }
}
