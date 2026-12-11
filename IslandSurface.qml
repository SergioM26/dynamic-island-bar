import QtQuick
import Quickshell.Services.UPower
import "Components"
import "Controllers"
import "Config"

Item {
    id: surface

    required property IslandController controller
    required property Component idleComponent
    required property Component volumeComponent
    required property Component brightnessComponent
    required property Component workspaceComponent
    required property Component authenticationComponent
    required property Component sessionComponent
    required property Component powerProfileComponent
    required property Component appLauncherComponent
    required property Component clipboardComponent
    required property Component mediaComponent
    required property Component wallpaperComponent

    width: controller.targetSize.width
    height: controller.targetSize.height
    anchors.horizontalCenter: parent.horizontalCenter
    y: Theme.islandTopMargin

    readonly property var battery: UPower.displayDevice
    readonly property color batteryColor:
        battery.state === UPowerDeviceState.Charging ? Theme.batteryChargingColor :
        battery.percentage <= 0.15 ? Theme.batteryLowColor :
        battery.percentage <= 0.30 ? Theme.batteryWarningColor : Theme.batteryNormalColor

    Behavior on width {
        NumberAnimation {
            duration: Theme.morphDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: Theme.morphDuration
            easing.type: Easing.OutCubic
        }
    }

    IslandForm {
        anchors.fill: parent
        borderColor: surface.batteryColor
        borderWidth: surface.controller.inputActive ? 0 : Theme.borderWidth
        shadowBlur: surface.controller.largePanelActive
            ? Theme.panelShadowBlur : Theme.compactShadowBlur
        shadowOpacity: surface.controller.largePanelActive
            ? Theme.panelShadowOpacity : Theme.compactShadowOpacity
        shadowVerticalOffset: surface.controller.largePanelActive
            ? Theme.panelShadowVerticalOffset : Theme.compactShadowVerticalOffset
        // Follow the animated height directly. Animating radius separately made
        // the island briefly look rectangular during the idle hover morph.
        cornerRadius: surface.controller.largePanelActive
            ? Math.min(
                surface.controller.mediaActive
                    ? Theme.mediaRadius
                    : surface.controller.wallpaperActive
                    ? Theme.wallpaperRadius
                    : surface.controller.launcherActive || surface.controller.clipboardActive
                    ? Theme.launcherRadius
                    : Theme.authenticationRadius,
                height / 2
            )
            : height / 2
    }

    Loader {
        id: idleLoader
        anchors.fill: parent
        sourceComponent: surface.idleComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === IslandController.Idle ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Binding {
        target: idleLoader.item
        property: "expanded"
        value: surface.controller.expanded
        when: idleLoader.status === Loader.Ready
    }

    Binding {
        target: surface.controller
        property: "transientInteractionActive"
        value: (volumeLoader.item?.interacting ?? false)
            || (brightnessLoader.item?.interacting ?? false)
    }

    Loader {
        id: volumeLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.volumeComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === IslandController.Volume ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: brightnessLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.brightnessComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === IslandController.Brightness ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: workspaceLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.workspaceComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === IslandController.Workspace ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: authenticationLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.authenticationComponent
        visible: opacity > 0
        opacity: surface.controller.authenticationContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: sessionLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.sessionComponent
        visible: opacity > 0
        opacity: surface.controller.sessionContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: powerProfileLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.powerProfileComponent
        visible: opacity > 0
        opacity: surface.controller.powerProfileContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: appLauncherLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.appLauncherComponent
        visible: opacity > 0
        opacity: surface.controller.launcherContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: clipboardLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.clipboardComponent
        visible: opacity > 0
        opacity: surface.controller.clipboardContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: mediaLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.mediaComponent
        visible: opacity > 0
        opacity: surface.controller.mediaContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: wallpaperLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.wallpaperComponent
        visible: opacity > 0
        opacity: surface.controller.wallpaperContentVisible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    HoverHandler {
        enabled: surface.controller.currentView === IslandController.Idle
            && !surface.controller.inputActive
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: surface.controller.expanded = hovered
    }

    Connections {
        target: surface.controller

        function onCurrentViewChanged() {
            if (surface.controller.currentView !== IslandController.Idle)
                surface.controller.expanded = false
        }
    }
}
