import QtQuick
import QtQml
import "../Services"
import "../Config"

Item {
    id: controller

    required property real screenWidth
    required property real screenHeight
    required property string screenName
    // Fallback host when a service has not recorded a monitor.
    required property bool primaryScreen

    readonly property bool brightnessHost:
        screenName === BrightnessService.activeMonitorName
    readonly property bool workspaceHost: screenName === WorkspaceService.monitorName

    // Base view: "idle", "volume", "brightness", "workspace", "notice", or
    // "overlay".
    // Every interactive panel uses "overlay"; shapedOverlay names it.
    // Strings rather than an enum keep new views safe across hot reloads.
    property string currentView: "idle"
    property bool expanded: false
    // Width the hover bar needs, reported by the idle view.
    property real hoverBarWidth: Theme.idleWidth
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
    readonly property real clipboardTargetHeight: ClipboardService.expanded
        ? Theme.tabsHeaderHeight + Theme.clipboardExpandedHeight + Theme.launcherBottomPadding
        : Theme.launcherHeaderHeight
        + Math.max(1, Math.min(ClipboardService.resultCount, Theme.launcherMaximumRows))
            * Theme.launcherRowHeight
        + Theme.launcherListTopPadding
        + Theme.launcherBottomPadding

    // Every interactive overlay, in one place. Adding a view means adding an
    // entry here and its Component to Island.qml's overlayComponents.
    // service: emits visibleChanged; omitted for PolicyKit, which uses signals.
    // isOpen:  whether its service currently requests it.
    // close:   asks its service to close; omitted when the service ends itself.
    // host:    whether this monitor's island should display it.
    // modal:   dims every screen and captures pointer input until it closes.
    //          Non-modal overlays instead close on a click outside the island.
    // large:   uses the large-panel shadow and the given fixed radius.
    // size:    target island size while the overlay is shaped.
    readonly property var overlays: ({
        authentication: {
            isOpen: () => PolkitService.active,
            host: () => controller.hostedOn(PolkitService.hostMonitorName),
            modal: true,
            large: true,
            radius: Theme.authenticationRadius,
            size: () => Qt.size(Theme.authenticationWidth, PolkitService.contentHeight)
        },
        session: {
            service: PowerMenuService,
            isOpen: () => PowerMenuService.visible,
            close: () => PowerMenuService.closeMenu(),
            host: () => controller.hostedOn(PowerMenuService.hostMonitorName),
            modal: true,
            large: false,
            size: () => PowerMenuService.compact
                ? Qt.size(Theme.optionConfirmWidth, Theme.optionConfirmHeight)
                : Qt.size(Theme.sessionWidth, Theme.sessionHeight)
        },
        launcher: {
            service: AppLauncherService,
            isOpen: () => AppLauncherService.visible,
            close: () => AppLauncherService.close(),
            host: () => controller.hostedOn(AppLauncherService.hostMonitorName),
            modal: true,
            large: true,
            radius: Theme.launcherRadius,
            size: () => Qt.size(Theme.launcherWidth, controller.launcherTargetHeight)
        },
        clipboard: {
            service: ClipboardService,
            isOpen: () => ClipboardService.visible,
            close: () => ClipboardService.close(),
            host: () => controller.hostedOn(ClipboardService.hostMonitorName),
            modal: true,
            large: true,
            radius: Theme.launcherRadius,
            size: () => Qt.size(Theme.launcherWidth, controller.clipboardTargetHeight)
        },
        tabs: {
            service: TabsService,
            isOpen: () => TabsService.visible,
            close: () => TabsService.close(),
            host: () => controller.hostedOn(TabsService.hostMonitorName),
            modal: false,
            large: true,
            radius: Theme.tabsRadius,
            size: () => Qt.size(Theme.tabsWidth,
                Theme.tabsHeaderHeight + controller.tabContentHeight)
        },
        timerAlert: {
            service: TimerService,
            isOpen: () => TimerService.ringing,
            close: () => TimerService.dismiss(),
            host: () => controller.hostedOn(TimerService.hostMonitorName),
            modal: false,
            large: false,
            size: () => Qt.size(Theme.timerAlertWidth, Theme.timerAlertHeight)
        },
        locking: {
            service: LockService,
            isOpen: () => LockService.visible,
            close: () => {},
            host: () => controller.hostedOn(LockService.hostMonitorName),
            modal: false,
            large: false,
            size: () => Qt.size(Theme.lockPadlockWidth, Theme.idleHeight)
        },
        // Over the frozen screens: no outside click closes it, since every
        // click there chooses what to capture.
        screenshot: {
            service: ScreenshotService,
            isOpen: () => ScreenshotService.visible,
            close: () => ScreenshotService.close(),
            host: () => controller.hostedOn(ScreenshotService.hostMonitorName),
            modal: false,
            canvas: true,
            large: false,
            size: () => ScreenshotService.done
                ? Qt.size(Theme.screenshotDoneWidth, Theme.screenshotDoneHeight)
                : Qt.size(Theme.screenshotWidth, Theme.screenshotHeight)
        },
        wallpaper: {
            service: WallpaperService,
            isOpen: () => WallpaperService.visible,
            close: () => WallpaperService.close(),
            host: () => controller.hostedOn(WallpaperService.hostMonitorName),
            modal: false,
            large: true,
            radius: Theme.wallpaperRadius,
            size: () => Qt.size(Theme.wallpaperWidth, Theme.wallpaperHeight)
        }
    })

    // Height of the current tab's content, below the tab row.
    readonly property real tabContentHeight: {
        switch (TabsService.currentTab) {
        case "media": return Theme.mediaTabHeight
        case "battery": return Theme.batteryTabHeight
        case "calendar": return Theme.calendarTabHeight
        case "timer": return Theme.timerTabHeight
        case "wifi":
        case "bluetooth": return Theme.connectionTabHeight
        case "sound": {
            const rows = BrightnessService.externalAvailable ? 4 : 3
            // Sound card: padding, hero, chooser, volume and microphone.
            const card = Theme.soundCardPadding * 2 + Theme.soundHeroHeight
                + Theme.soundSectionSpacing
                + (VolumeService.outputIds.length > 1
                    ? Theme.soundOutputHeight + Theme.soundSectionSpacing : 0)
                + 2 * Theme.soundRowHeight + Theme.soundRowSpacing
            // Display: its title and one row per screen.
            const display = Theme.soundSectionSpacing + Theme.soundCaptionHeight
                + (rows - 2) * Theme.soundRowHeight + (rows - 3) * Theme.soundRowSpacing
            return card + display + Theme.tabBottomPadding
        }
        default: return Theme.connectionTabHeight
        }
    }

    readonly property var overlayNames: Object.keys(overlays)

    // A modal overlay is open somewhere. The scrim and layer follow this on
    // every monitor, not only on the host.
    readonly property bool modalOpen:
        overlayNames.some(name => overlays[name].modal && overlays[name].isOpen())
    // The non-modal overlay open on this monitor, closed by a click outside.
    readonly property string dismissibleOverlay:
        overlayNames.find(name => !overlays[name].modal && !overlays[name].canvas
            && overlays[name].isOpen() && overlays[name].host()) ?? ""

    readonly property bool inputActive: activeOverlay !== ""
    readonly property bool largePanelActive: overlays[activeOverlay]?.large ?? false
    readonly property real overlayRadius: overlays[activeOverlay]?.radius ?? 0
    readonly property bool transientOverlayActive:
        currentView === "volume"
            || currentView === "brightness"
            || currentView === "notice"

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
                ? Qt.size(Theme.workspaceNoticePadding * 2
                    + Math.max(1, WorkspaceService.monitorWorkspaceCount) * Theme.workspaceDotHitWidth
                    + Theme.workspaceActiveDotWidth - Theme.workspaceDotSize,
                    Theme.idleHeight)
            : currentView === "volume" || currentView === "brightness"
                ? Qt.size(Theme.controlWidth, Theme.controlHeight)
            : currentView === "notice"
                ? (NotificationService.kind === "attention"
                    ? Qt.size(Theme.attentionWidth, Theme.attentionHeight)
                    : Qt.size(Theme.noticeWidth, Theme.noticeHeight))
                : expanded
                    ? Qt.size(hoverBarWidth, Theme.idleHeight)
                    : Qt.size(Theme.idleWidth
                        + (StatusService.hasSideContent ? Theme.sideSlotWidth * 2 : 0),
                        Theme.idleHeight)

    readonly property real maximumSurfaceWidth:
        Math.max(1, screenWidth - Theme.screenEdgeMargin * 2)
    readonly property real maximumSurfaceHeight:
        Math.max(1, screenHeight - Theme.islandTopMargin - Theme.screenEdgeMargin)
    readonly property size targetSize: Qt.size(
        Math.min(unconstrainedTargetSize.width, maximumSurfaceWidth),
        Math.min(unconstrainedTargetSize.height, maximumSurfaceHeight)
    )

    function hostedOn(monitorName: string): bool {
        return monitorName.length > 0 ? monitorName === screenName : primaryScreen
    }

    // A notification or a window asking for attention, waiting for this
    // monitor. It shows when the island is otherwise at rest: a volume change
    // or an open view takes the island first, and the notice comes back after.
    readonly property bool noticePending: NotificationService.kind !== ""
        && NotificationService.hostMonitorName === screenName

    function refreshNotice(): void {
        if (inputActive || transitionPhase !== "")
            return
        if (noticePending && currentView === "idle")
            currentView = "notice"
        else if (!noticePending && currentView === "notice")
            currentView = "idle"
    }

    onNoticePendingChanged: refreshNotice()
    onInputActiveChanged: refreshNotice()
    onTransitionPhaseChanged: refreshNotice()

    // The notification's time only runs while it is on screen.
    Binding {
        target: NotificationService
        property: "displayed"
        value: controller.currentView === "notice"
        when: NotificationService.hostMonitorName === controller.screenName
            || (NotificationService.hostMonitorName === "" && controller.primaryScreen)
        restoreMode: Binding.RestoreNone
    }

    function isHost(name: string): bool {
        return overlays[name].host()
    }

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
        model: controller.overlayNames.filter(name => controller.overlays[name].service)

        delegate: Connections {
            required property string modelData
            target: controller.overlays[modelData].service

            function onVisibleChanged() {
                controller.handleServiceOverlay(modelData, controller.overlays[modelData].isOpen())
            }
        }
    }

    Connections {
        target: PolkitService

        function onAuthenticationStarted() {
            const host = controller.isHost("authentication")
            if (host)
                FocusService.capture()

            controller.closeOtherServices("authentication")

            if (!host)
                return

            FocusService.hold()
            controller.engage("authentication")
        }

        function onAuthenticationEnded() {
            if (controller.activeOverlay !== "authentication")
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

            if (!PolkitService.active) {
                controller.currentView = "idle"
                controller.refreshNotice()
            }
        }
    }
}

