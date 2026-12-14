import QtQuick
import Quickshell.Services.UPower
import "Components"
import "Controllers"
import "Config"
import "Services"

Item {
    id: surface

    required property IslandController controller
    required property Component idleComponent
    required property Component volumeComponent
    required property Component brightnessComponent
    required property Component workspaceComponent
    required property Component noticeComponent
    // Overlay name → Component, matching the controller's registry.
    required property var overlayComponents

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
        SpringAnimation {
            spring: Theme.morphSpring
            damping: Theme.morphDamping
            epsilon: Theme.morphEpsilon
        }
    }

    Behavior on height {
        SpringAnimation {
            spring: Theme.morphSpring
            damping: Theme.morphDamping
            epsilon: Theme.morphEpsilon
        }
    }

    IslandForm {
        anchors.fill: parent
        attached: Settings.attachedIsland
        borderColor: surface.batteryColor
        // The battery ring only fits the floating shape; the attached island
        // reports battery state through its status slot instead.
        borderWidth: surface.controller.inputActive || Settings.attachedIsland
            ? 0 : Theme.borderWidth
        shadowBlur: surface.controller.largePanelActive
            ? Theme.panelShadowBlur : Theme.compactShadowBlur
        shadowOpacity: surface.controller.largePanelActive
            ? Theme.panelShadowOpacity : Theme.compactShadowOpacity
        shadowVerticalOffset: surface.controller.largePanelActive
            ? Theme.panelShadowVerticalOffset : Theme.compactShadowVerticalOffset
        // Follow the animated height directly. Animating radius separately made
        // the island briefly look rectangular during the idle hover morph.
        cornerRadius: surface.controller.largePanelActive
            ? Math.min(surface.controller.overlayRadius, height / 2)
            : surface.controller.currentView === "notice"
                ? Math.min(Theme.noticeRadius, height / 2)
                : height / 2
    }

    Loader {
        id: idleLoader
        anchors.fill: parent
        clip: true
        sourceComponent: surface.idleComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === "idle" ? 1 : 0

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
        target: idleLoader.item
        property: "screenName"
        value: surface.controller.screenName
        when: idleLoader.status === Loader.Ready
    }

    Binding {
        target: surface.controller
        property: "hoverBarWidth"
        value: idleLoader.item?.hoverBarWidth ?? Theme.idleWidth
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
            && surface.controller.currentView === "volume" ? 1 : 0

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
            && surface.controller.currentView === "brightness" ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    Loader {
        id: noticeLoader
        anchors.fill: parent
        clip: true
        active: surface.controller.currentView === "notice" || opacity > 0
        sourceComponent: surface.noticeComponent
        visible: opacity > 0
        opacity: surface.controller.baseContentVisible
            && surface.controller.currentView === "notice" ? 1 : 0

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
            && surface.controller.currentView === "workspace" ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    // One loader per overlay; only the active overlay's content is revealed.
    // A view is created the first time it opens on this monitor and is then
    // kept, so later switches behave as if every view were preloaded.
    Repeater {
        model: surface.controller.overlayNames

        Loader {
            required property string modelData
            readonly property bool current: surface.controller.activeOverlay === modelData
            property bool used: false

            onCurrentChanged: {
                if (current)
                    used = true
            }

            anchors.fill: parent
            clip: true
            active: current || used
            asynchronous: true
            sourceComponent: surface.overlayComponents[modelData]
            visible: opacity > 0
            opacity: surface.controller.activeOverlay === modelData
                && surface.controller.overlayContentVisible ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }
    }

    // Expand into the hover bar after a short delay, and collapse a little
    // after the pointer leaves, so passing over the island does not flicker.
    HoverHandler {
        id: hover
        enabled: surface.controller.currentView === "idle"
            && !surface.controller.inputActive
        onHoveredChanged: hoverDelay.restart()
    }

    Timer {
        id: hoverDelay
        interval: hover.hovered ? Theme.hoverOpenDelay : Theme.hoverCloseDelay
        onTriggered: surface.controller.expanded = hover.hovered && hover.enabled
    }

    // Scrolling over the resting or hovered island changes the volume.
    WheelHandler {
        enabled: (surface.controller.currentView === "idle"
                || surface.controller.currentView === "volume")
            && !surface.controller.inputActive
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const steps = event.angleDelta.y / 120
            if (steps !== 0)
                VolumeService.setVolume(VolumeService.volume + steps * Settings.volumeStep)
        }
    }

    Connections {
        target: surface.controller

        function onCurrentViewChanged() {
            if (surface.controller.currentView !== "idle")
                surface.controller.expanded = false
        }
    }
}
