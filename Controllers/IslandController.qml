import QtQuick
import QtQml
import "../Services"
import "../Config"

Item {
    id: controller

    required property bool authenticationHost
    required property real screenWidth
    required property real screenHeight
    property bool sessionHost: false
    property bool brightnessHost: false
    property bool workspaceHost: false
    property bool powerProfileHost: false
    property bool launcherHost: false
    property bool clipboardHost: false
    property bool mediaHost: false
    property bool wallpaperHost: false

    // Base view: "idle", "volume", "brightness", "workspace", or "overlay".
    // Every interactive panel uses "overlay"; shapedOverlay names it.
    // Strings rather than an enum keep new views safe across hot reloads.
    property string currentView: "idle"
    property bool expanded: false
    property bool baseContentVisible: true
    property bool transientInteractionActive: false

    // Overlay state. Only one overlay can be engaged at a time.
    // activeOverlay:   the engaged overlay, from its request until its exit ends.
    // shapedOverlay:   the overlay whose shape the island currently has.
    // overlayContentVisible: whether that overlay's content is revealed.
    property string activeOverlay: ""
    property string shapedOverlay: ""
    property bool overlayContentVisible: false

    readonly property real launcherTargetHeight:
        Theme.launcherHeaderHeight
        + Math.max(1, Math.min(AppLauncherService.resultCount, Theme.launcherMaximumRows))
            * Theme.launcherRowHeight
        + Theme.launcherListTopPadding
        + Theme.launcherBottomPadding
    readonly property real clipboardTargetHeight:
        Theme.launcherHeaderHeight
        + Math.max(1, Math.min(ClipboardService.resultCount, Theme.launcherMaximumRows))
            * Theme.launcherRowHeight
        + Theme.launcherListTopPadding
        + Theme.launcherBottomPadding

    // Every interactive overlay, in one place.
    // isOpen:  whether its service currently requests it.
    // close:   asks its service to close; omitted when the service ends itself.
    // host:    whether this monitor's island should display it.
    // large:   uses the large-panel radius, shadow, and border.
    // size:    target island size while the overlay is shaped.
    readonly property var overlays: ({
        authentication: {
            isOpen: () => PolkitService.active,
            host: () => controller.authenticationHost,
            large: true,
            size: () => Qt.size(Theme.authenticationWidth, Theme.authenticationHeight)
        },
        session: {
            isOpen: () => PowerMenuService.visible,
            close: () => PowerMenuService.closeMenu(),
            host: () => controller.sessionHost,
            large: false,
            size: () => PowerMenuService.compact
                ? Qt.size(Theme.optionConfirmWidth, Theme.optionConfirmHeight)
                : Qt.size(Theme.sessionWidth, Theme.sessionHeight)
        },
        powerProfiles: {
            isOpen: () => PowerProfileMenuService.visible,
            close: () => PowerProfileMenuService.closeMenu(),
            host: () => controller.powerProfileHost,
            large: false,
            size: () => PowerProfileMenuService.compact
                ? Qt.size(Theme.optionConfirmWidth, Theme.optionConfirmHeight)
                : Qt.size(Theme.powerProfileWidth, Theme.powerProfileHeight)
        },
        launcher: {
            isOpen: () => AppLauncherService.visible,
            close: () => AppLauncherService.close(),
            host: () => controller.launcherHost,
            large: true,
            size: () => Qt.size(Theme.launcherWidth, controller.launcherTargetHeight)
        },
        clipboard: {
            isOpen: () => ClipboardService.visible,
            close: () => ClipboardService.close(),
            host: () => controller.clipboardHost,
            large: true,
            size: () => Qt.size(Theme.launcherWidth, controller.clipboardTargetHeight)
        },
        media: {
            isOpen: () => MediaService.visible,
            close: () => MediaService.close(),
            host: () => controller.mediaHost,
            large: true,
            size: () => Qt.size(Theme.mediaWidth, Theme.mediaHeight)
        },
        wallpaper: {
            isOpen: () => WallpaperService.visible,
            close: () => WallpaperService.close(),
            host: () => controller.wallpaperHost,
            large: true,
            size: () => Qt.size(Theme.wallpaperWidth, Theme.wallpaperHeight)
        }
    })

    // Overlays whose services report visibility through a `visible` property.
    readonly property var serviceOverlays: [
        { name: "session", service: PowerMenuService },
        { name: "powerProfiles", service: PowerProfileMenuService },
        { name: "launcher", service: AppLauncherService },
        { name: "clipboard", service: ClipboardService },
        { name: "media", service: MediaService },
        { name: "wallpaper", service: WallpaperService }
    ]

    // Per-overlay views of the shared state, consumed by IslandSurface and Island.
    readonly property bool authenticationActive: activeOverlay === "authentication"
    readonly property bool sessionActive: activeOverlay === "session"
    readonly property bool powerProfileActive: activeOverlay === "powerProfiles"
    readonly property bool launcherActive: activeOverlay === "launcher"
    readonly property bool clipboardActive: activeOverlay === "clipboard"
    readonly property bool mediaActive: activeOverlay === "media"
    readonly property bool wallpaperActive: activeOverlay === "wallpaper"
    readonly property bool authenticationEngaged: authenticationActive
    readonly property bool authenticationContentVisible:
        authenticationActive && overlayContentVisible
    readonly property bool sessionContentVisible: sessionActive && overlayContentVisible
    readonly property bool powerProfileContentVisible:
        powerProfileActive && overlayContentVisible
    readonly property bool launcherContentVisible: launcherActive && overlayContentVisible
    readonly property bool clipboardContentVisible: clipboardActive && overlayContentVisible
    readonly property bool mediaContentVisible: mediaActive && overlayContentVisible
    readonly property bool wallpaperContentVisible: wallpaperActive && overlayContentVisible

    readonly property bool inputActive: activeOverlay !== ""
    readonly property bool largePanelActive: overlays[activeOverlay]?.large ?? false
    readonly property bool transientOverlayActive:
        currentView === "volume"
            || currentView === "brightness"

    onTransientInteractionActiveChanged: {
        if (transientInteractionActive) {
            hideTimer.stop()
        } else if (currentView === "volume"
                   || currentView === "brightness") {
            hideTimer.restart()
        }
    }

    readonly property size unconstrainedTargetSize:
        currentView === "overlay" && shapedOverlay !== ""
            ? overlays[shapedOverlay].size()
            : currentView === "workspace"
                ? Qt.size(Theme.workspaceSize, Theme.workspaceSize)
            : currentView === "volume" || currentView === "brightness"
                ? Qt.size(Theme.controlWidth, Theme.controlHeight)
                : expanded
                    ? Qt.size(Theme.expandedWidth, Theme.expandedHeight)
                    : Qt.size(Theme.idleWidth, Theme.idleHeight)

    readonly property real maximumSurfaceWidth:
        Math.max(1, screenWidth - Theme.screenEdgeMargin * 2)
    readonly property real maximumSurfaceHeight:
        Math.max(1, screenHeight - Theme.islandTopMargin - Theme.screenEdgeMargin)
    readonly property size targetSize: Qt.size(
        Math.min(unconstrainedTargetSize.width, maximumSurfaceWidth),
        Math.min(unconstrainedTargetSize.height, maximumSurfaceHeight)
    )

    // Asks every other overlay's service to close. Authentication is never
    // closed here: it ends only when PolicyKit finishes.
    function closeOtherServices(name: string): void {
        for (const key in overlays) {
            const overlay = overlays[key]
            if (key !== name && overlay.close && overlay.isOpen())
                overlay.close()
        }
    }

    // Enter: fade current content, morph the empty island, then reveal content.
    function engage(name: string): void {
        hideTimer.stop()
        transitionTimer.stop()
        controller.activeOverlay = name
        controller.overlayContentVisible = false
        controller.baseContentVisible = false
        controller.transitionPhase = "enterMorph"
        transitionTimer.interval = Theme.contentTransitionDuration
        transitionTimer.restart()
    }

    // Exit performs the same three phases in reverse. If the island has not
    // morphed into the overlay yet, it returns to idle immediately.
    function disengage(name: string): void {
        if (controller.activeOverlay !== name)
            return

        transitionTimer.stop()
        controller.overlayContentVisible = false

        if (controller.shapedOverlay === name) {
            controller.transitionPhase = "exitMorph"
            transitionTimer.interval = Theme.contentTransitionDuration
            transitionTimer.restart()
        } else {
            controller.transitionPhase = ""
            controller.currentView = "idle"
            controller.shapedOverlay = ""
            controller.activeOverlay = ""
            controller.baseContentVisible = true
        }
    }

    function handleServiceOverlay(name: string, open: bool): void {
        if (!open) {
            disengage(name)
            return
        }

        closeOtherServices(name)

        if (!overlays[name].host())
            return

        if (PolkitService.active) {
            overlays[name].close()
            return
        }

        engage(name)
    }

    property string transitionPhase: ""

    Timer {
        id: transitionTimer
        onTriggered: {
            const name = controller.activeOverlay

            switch (controller.transitionPhase) {
            case "enterMorph":
                if (!controller.overlays[name]?.isOpen())
                    return
                controller.shapedOverlay = name
                controller.currentView = "overlay"
                controller.transitionPhase = "enterContent"
                interval = Theme.morphDuration
                restart()
                return
            case "enterContent":
                controller.transitionPhase = ""
                if (controller.overlays[name]?.isOpen())
                    controller.overlayContentVisible = true
                return
            case "exitMorph":
                controller.shapedOverlay = ""
                controller.currentView = "idle"
                controller.transitionPhase = "exitIdle"
                interval = Theme.morphDuration
                restart()
                return
            case "exitIdle":
                controller.transitionPhase = ""
                controller.activeOverlay = ""
                controller.baseContentVisible = true
                return
            }
        }
    }

    Instantiator {
        model: controller.serviceOverlays

        delegate: Connections {
            required property var modelData
            target: modelData.service

            function onVisibleChanged() {
                controller.handleServiceOverlay(modelData.name, modelData.service.visible)
            }
        }
    }

    Connections {
        target: PolkitService

        function onAuthenticationStarted() {
            if (controller.authenticationHost)
                FocusService.capture()

            controller.closeOtherServices("authentication")

            if (!controller.authenticationHost)
                return

            FocusService.hold()
            controller.engage("authentication")
        }

        function onAuthenticationEnded() {
            if (!controller.authenticationActive)
                return

            FocusService.restoreDelayed()
            controller.disengage("authentication")
        }
    }

    Connections {
        target: VolumeService

        function onAudioUpdated() {
            if (!Settings.enableVolumeFeedback || controller.inputActive)
                return

            controller.currentView = "volume"
            hideTimer.restart()
        }
    }

    Connections {
        target: BrightnessService

        function onBrightnessUpdated() {
            if (!Settings.enableBrightnessFeedback
                    || controller.inputActive
                    || !controller.brightnessHost)
                return

            controller.currentView = "brightness"
            hideTimer.restart()
        }
    }

    Connections {
        target: WorkspaceService

        function onWorkspaceActivated() {
            if (!Settings.enableWorkspaceFeedback
                    || controller.inputActive
                    || !controller.workspaceHost)
                return

            controller.currentView = "workspace"
            hideTimer.restart()
        }
    }

    Timer {
        id: hideTimer
        interval: controller.currentView === "workspace" ? 1200 : 2000
        onTriggered: {
            if (controller.transientInteractionActive)
                return

            if (!PolkitService.active)
                controller.currentView = "idle"
        }
    }
}
