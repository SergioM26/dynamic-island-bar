pragma Singleton

import QtQuick

QtObject {
    readonly property real uiScale: Math.max(0.5, Settings.uiScale)

    // Island geometry
    readonly property real idleWidth: 128 * uiScale
    // The attached island sits flush with the edge, so it needs less height
    // to read as the same size; a lower, wider shape also lets the ears flare.
    readonly property real compactHeight: Settings.attachedIsland ? 36 : 40
    readonly property real idleHeight: compactHeight * uiScale
    readonly property real controlWidth: 240 * uiScale
    // Feedback keeps the resting height and only grows sideways.
    readonly property real controlHeight: idleHeight
    readonly property real authenticationWidth: tabsWidth
    readonly property real authenticationHeight: 230 * uiScale
    readonly property real authenticationRadius: tabsRadius
    readonly property real sessionWidth: 300 * uiScale
    readonly property real sessionHeight: 92 * uiScale
    readonly property real launcherWidth: wallpaperWidth
    readonly property real launcherHeaderHeight: tabsHeaderHeight + searchFieldHeight + searchFieldBottomMargin
    readonly property real launcherBottomPadding: 10 * uiScale
    readonly property real launcherListTopPadding: 0
    readonly property real launcherRowHeight: 38 * uiScale
    readonly property int launcherMaximumRows: 6
    readonly property real launcherRadius: 28 * uiScale
    readonly property real tabsWidth: 390 * uiScale
    readonly property real tabsRadius: 30 * uiScale
    readonly property real tabsHeaderHeight: 44 * uiScale
    readonly property real tabsHorizontalPadding: 18 * uiScale
    readonly property real tabButtonSize: 28 * uiScale
    readonly property real tabButtonSpacing: 2 * uiScale
    readonly property real tabIconSize: 15 * uiScale
    readonly property real tabTitleFontSize: 13 * uiScale
    readonly property real tabSectionSpacing: 14 * uiScale
    readonly property real tabCaptionFontSize: 11 * uiScale
    readonly property real tabBottomPadding: 18 * uiScale
    readonly property real batteryPercentFontSize: 28 * uiScale
    readonly property real batteryChargeHeight: 34 * uiScale
    readonly property real settingRowHeight: 36 * uiScale
    readonly property real segmentHeight: 34 * uiScale
    readonly property real segmentRadius: 11 * uiScale
    readonly property real segmentInset: 3 * uiScale
    readonly property real switchWidth: 38 * uiScale
    readonly property real switchHeight: 22 * uiScale
    readonly property real focusRingWidth: 1.5 * uiScale
    readonly property real calendarHeroWidth: 112 * uiScale
    // Timer tab: a large ring with the time inside, presets and the
    // controls beside it.
    readonly property real timerRingSize: 148 * uiScale
    readonly property real timerRingWidth: 8 * uiScale
    readonly property real timerTimeFontSize: 34 * uiScale
    readonly property real timerChipHeight: 28 * uiScale
    readonly property real timerChipSpacing: 6 * uiScale
    readonly property real timerControlSize: 44 * uiScale
    readonly property real timerTabHeight: timerRingSize + 6 * uiScale + tabBottomPadding
    // "Time's up" alert.
    readonly property real timerAlertWidth: 260 * uiScale
    readonly property real timerAlertHeight: 64 * uiScale
    // Notifications, and windows asking for attention.
    readonly property real noticeWidth: 440 * uiScale
    readonly property real noticeHeight: 78 * uiScale
    readonly property real noticeRadius: 24 * uiScale
    readonly property real noticePadding: 20 * uiScale
    readonly property real noticeIconSize: 42 * uiScale
    readonly property real noticeTitleFontSize: 15 * uiScale
    readonly property real attentionWidth: 420 * uiScale
    readonly property real attentionHeight: 58 * uiScale
    readonly property real attentionIconSize: 34 * uiScale
    readonly property color noticeAttentionColor: "#ff8a80"
    // Screenshots: the mode strip, then the shot once it is copied.
    readonly property real screenshotStripPadding: 9 * uiScale
    readonly property real screenshotWidth: 330 * uiScale
    readonly property real screenshotHeight: segmentHeight + screenshotStripPadding * 2
    readonly property real screenshotDoneWidth: 290 * uiScale
    readonly property real screenshotDoneHeight: 64 * uiScale
    readonly property real screenshotThumbnailWidth: 64 * uiScale
    readonly property real screenshotThumbnailHeight: 42 * uiScale
    readonly property real screenshotOutlineWidth: 2 * uiScale
    readonly property real screenshotLabelFontSize: 12 * uiScale
    readonly property real timerAlertRingSize: 30 * uiScale

    // Lock screen (lock.qml): the clock and the password field centered over
    // the blurred wallpaper, small pills along the bottom edge, and the island
    // as a padlock.
    readonly property real lockPadlockWidth: 84 * uiScale
    readonly property real lockPadlockSize: 20 * uiScale
    readonly property real lockClockFontSize: 168 * uiScale
    readonly property real lockDateFontSize: 26 * uiScale
    readonly property real lockClockTop: 0.24
    readonly property real lockFieldWidth: 360 * uiScale
    readonly property real lockFieldHeight: 52 * uiScale
    readonly property real lockFieldFontSize: 17 * uiScale
    readonly property real lockMessageFontSize: 14 * uiScale
    readonly property real lockPillHeight: 48 * uiScale
    readonly property real lockPillFontSize: 15 * uiScale
    readonly property real lockPillMaxWidth: 420 * uiScale
    readonly property real lockButtonSize: 52 * uiScale
    readonly property real lockEdgeMargin: 40 * uiScale
    readonly property real lockBlur: 1.0
    readonly property real lockDim: 0.42
    readonly property color lockGlassColor: Qt.rgba(0, 0, 0, 0.5)
    readonly property color lockFieldIdleBorder: Qt.rgba(1, 1, 1, 0.16)
    readonly property int lockFadeDuration: Math.round(380 * motionFactor)
    readonly property real calendarHeroTopMargin: 2 * uiScale
    readonly property real calendarHeroFontSize: 46 * uiScale
    readonly property real calendarHeaderHeight: 26 * uiScale
    readonly property real calendarNavSize: 24 * uiScale
    readonly property real calendarNavIconSize: 13 * uiScale
    readonly property real calendarNavInset: 6 * uiScale
    readonly property real calendarWeekdayHeight: 20 * uiScale
    readonly property real calendarCellWidth:
        (tabsWidth - tabsHorizontalPadding * 2 - calendarHeroWidth + calendarNavInset) / 7
    readonly property real calendarCellHeight: 26 * uiScale
    readonly property real calendarTodaySize: 22 * uiScale
    readonly property real calendarDayFontSize: 12 * uiScale
    readonly property real calendarTabHeight: calendarHeaderHeight + calendarWeekdayHeight
        + calendarCellHeight * 6 + tabBottomPadding / 2
    readonly property real connectionHeroHeight: 52 * uiScale
    readonly property real connectionBadgeSize: 36 * uiScale
    readonly property real connectionHeroFontSize: 15 * uiScale
    readonly property real connectionListTopMargin: 8 * uiScale
    readonly property real connectionRowHeight: 34 * uiScale
    readonly property real connectionPasswordHeight: 40 * uiScale
    readonly property int connectionVisibleRows: 5
    readonly property real connectionSectionHeight: 26 * uiScale
    readonly property real connectionTabHeight: connectionHeroHeight + connectionListTopMargin
        + connectionRowHeight * connectionVisibleRows + tabBottomPadding / 2
    readonly property real searchFieldHeight: 36 * uiScale
    readonly property real searchFieldBottomMargin: 8 * uiScale
    readonly property real searchFieldFontSize: 14 * uiScale
    readonly property real wallpaperHeaderHeight: tabsHeaderHeight
    readonly property real rowFocusInset: 6 * uiScale
    readonly property real soundRowSpacing: 2 * uiScale
    readonly property real soundRowHeight: sliderIconHitSize
    // Sound & Display hero (current output) and output chooser.
    readonly property real soundHeroHeight: 40 * uiScale
    readonly property real soundBadgeSize: 36 * uiScale
    readonly property real soundHeroFontSize: 26 * uiScale
    readonly property real soundOutputHeight: 30 * uiScale
    readonly property real soundSectionSpacing: 10 * uiScale
    // The sound block: a faint card holding the output, chooser, volume, and
    // microphone, apart from the display section below.
    readonly property real soundCardPadding: 10 * uiScale
    readonly property real soundCardRadius: 18 * uiScale
    readonly property color soundCardColor: Qt.rgba(1, 1, 1, 0.045)
    readonly property real soundCaptionHeight: 22 * uiScale
    readonly property real batteryTabHeight: batteryChargeHeight + segmentHeight
        + settingRowHeight * 2 + tabSectionSpacing * 3 + tabBottomPadding
    readonly property real wallpaperWidth: 480 * uiScale
    readonly property real wallpaperHeight: 118 * uiScale + wallpaperHeaderHeight
    readonly property real wallpaperRadius: 28 * uiScale
    // Beside the clock at rest: one state icon on the left, one activity on
    // the right. Both slots share a width so the clock stays centered.
    readonly property real statusIconSize: 14 * uiScale
    readonly property real sideSlotWidth: 16 * uiScale
    readonly property real sideSlotGap: 8 * uiScale
    // Hover bar
    readonly property real barPadding: 6 * uiScale
    readonly property real barGroupGap: 12 * uiScale
    readonly property real barButtonHeight: 28 * uiScale
    readonly property real barButtonPadding: 7 * uiScale
    readonly property real barButtonRadius: 9 * uiScale
    readonly property real barIconSize: 15 * uiScale
    readonly property real barTextFontSize: 12 * uiScale
    readonly property real workspaceDotSize: 6 * uiScale
    readonly property real workspaceActiveDotWidth: 16 * uiScale
    readonly property real workspaceDotHitWidth: 16 * uiScale
    // Workspace notice: side padding, and how long it shows the previous
    // workspace before the pill slides to the new one.
    readonly property real workspaceNoticePadding: 14 * uiScale
    readonly property int workspaceSlideDelay: 160
    readonly property int hoverOpenDelay: 90
    readonly property int hoverCloseDelay: 260
    readonly property real islandTopMargin: Settings.attachedIsland ? 0 : 5 * uiScale
    // Concave corners joining the attached island to the top edge.
    readonly property real islandEarRadius: 18 * uiScale
    readonly property real screenCornerRadius: 14 * uiScale
    readonly property real screenEdgeMargin: 16 * uiScale
    // Attached, windows start right below the island instead of leaving a band
    // of wallpaper between them.
    readonly property real exclusiveZone: Settings.attachedIsland ? idleHeight : 40 * uiScale

    // Motion
    readonly property real motionFactor: Settings.reduceMotion ? 0.35 : 1
    readonly property int pressDuration: Math.round(90 * motionFactor)
    readonly property int morphDuration: Math.round(320 * motionFactor)
    readonly property int contentTransitionDuration: Math.round(160 * motionFactor)
    readonly property int detailTransitionDuration: Math.round(200 * motionFactor)
    readonly property int colorTransitionDuration: Math.round(220 * motionFactor)
    readonly property int optionCenterDuration: Math.round(280 * motionFactor)
    readonly property int optionConfirmHoldDuration: 250
    readonly property int optionConfirmDuration:
        optionCenterDuration + morphDuration + optionConfirmHoldDuration
    // Island size changes use a spring so an interrupted morph keeps its
    // velocity. These values reach 95% in about 210 ms with a ~3% overshoot
    // and settle in about 420 ms; reduced motion removes the overshoot.
    readonly property real morphSpring: Settings.reduceMotion ? 10 : 3.0
    readonly property real morphDamping: Settings.reduceMotion ? 1 : 0.3
    readonly property real morphEpsilon: 0.25

    // Semantic colors
    // The single accent marks the live activity and active choices; red is
    // kept for urgent states. See docs/DESIGN.md, "Color".
    readonly property color accentColor: "#f2b544"
    readonly property color alertColor: "#ff5a4e"
    readonly property color statusIconColor: "#a8a8a8"
    readonly property color disabledIconColor: "#5a5a5a"
    readonly property color barButtonHoverColor: "#1f1f1f"
    readonly property color segmentTrackColor: "#161616"
    readonly property color segmentSelectionColor: "#2a2a2a"
    readonly property color switchTrackColor: "#3a3a3a"
    readonly property color barSeparatorColor: "#2e2e2e"
    readonly property color surfaceColor: "black"
    readonly property color primaryTextColor: "white"
    readonly property color secondaryTextColor: "#a0a0a0"
    readonly property color primaryFillColor: "white"
    readonly property color primaryPressedColor: "#d0d0d0"
    readonly property color interactiveSurfaceColor: "#202020"
    readonly property color interactiveHoverColor: "#303030"
    readonly property color interactivePressedColor: "#3a3a3a"
    readonly property color selectedSurfaceColor: "#242424"
    readonly property color placeholderColor: "#202020"
    readonly property color badgeColor: "#303030"
    readonly property color dividerColor: "#808080"
    readonly property color focusRingColor: "#d0d0d0"
    readonly property color textSelectionColor: "#d0d0d0"
    readonly property color controlTrackColor: "#333333"
    readonly property color controlProgressColor: accentColor
    readonly property color modalScrimColor: "#4d000000"
    readonly property color screenshotDimColor: "#73000000"
    readonly property color screenshotOutlineColor: "#e6ffffff"
    readonly property color screenshotLabelColor: "#cc000000"
    readonly property color thumbnailBorderColor: "#383838"
    readonly property color errorColor: "#ff5f5f"

    // Component colors
    readonly property color sliderThumbColor: "#FAFAFA"
    readonly property color sliderThumbBorderColor: "#666666"
    readonly property color batteryNormalColor: "black"
    readonly property color batteryChargingColor: "lime"
    readonly property color batteryLowColor: "red"
    readonly property color batteryWarningColor: "yellow"
    readonly property color sessionSelectionColor: "#f5f5f5"
    readonly property color sessionIconColor: "white"

    // Typography
    readonly property string displayFontFamily: Settings.displayFontFamily
    readonly property string bodyFontFamily: Settings.bodyFontFamily
    readonly property string dataFontFamily: Settings.displayFontFamily
    readonly property real clockFontSize: 16 * uiScale
    readonly property int clockFontWeight: Font.Medium
    // Slightly tight tracking, as Apple's status-bar clock uses.
    readonly property real clockLetterSpacing: -0.2 * uiScale
    readonly property real authenticationTitleFontSize: 18 * uiScale
    readonly property real authenticationDetailFontSize: 11 * uiScale
    readonly property real authenticationInputFontSize: 14 * uiScale
    readonly property real buttonFontSize: 12 * uiScale
    readonly property real buttonHorizontalPadding: 14 * uiScale
    readonly property real buttonHeight: 34 * uiScale
    readonly property real buttonRadius: 10 * uiScale
    readonly property real optionLabelFontSize: 14 * uiScale
    readonly property real launcherInputFontSize: 18 * uiScale
    readonly property real launcherCounterFontSize: 12 * uiScale
    readonly property real launcherRowFontSize: 13 * uiScale
    readonly property real launcherDescriptionFontSize: 11 * uiScale
    readonly property real launcherFallbackIconFontSize: 15 * uiScale

    // Surface
    readonly property real borderWidth: 2 * uiScale
    readonly property real compactShadowBlur: 0.72
    readonly property real compactShadowOpacity: 0.5
    readonly property real compactShadowVerticalOffset: 2 * uiScale
    readonly property real panelShadowBlur: 0.9
    readonly property real panelShadowOpacity: 0.4
    readonly property real panelShadowVerticalOffset: 4 * uiScale

    // Authentication
    readonly property real authenticationContentWidth: 340 * uiScale
    readonly property real authenticationElementSpacing: 12 * uiScale
    readonly property real authenticationTextSpacing: 6 * uiScale
    readonly property real authenticationSectionSpacing: 18 * uiScale
    readonly property real authenticationInputHeight: 40 * uiScale
    readonly property real authenticationInputPadding: 14 * uiScale
    readonly property real authenticationPasswordSpacing: 3 * uiScale
    readonly property real authenticationLockSize: 18 * uiScale
    readonly property real authenticationButtonHeight: 32 * uiScale
    readonly property real authenticationBadgeSize: 30 * uiScale
    readonly property real authenticationErrorHeight: 16 * uiScale

    // Session menu
    readonly property real sessionButtonSize: 46 * uiScale
    readonly property real sessionButtonSpacing: 18 * uiScale
    readonly property real optionStripHeight: 92 * uiScale
    readonly property real optionStripTopPadding: 11 * uiScale
    readonly property real optionStripLabelTop: 64 * uiScale
    readonly property real optionConfirmWidth: 200 * uiScale
    readonly property real optionConfirmHeight: optionStripHeight

    // App launcher
    readonly property real launcherHorizontalPadding: 28 * uiScale
    readonly property real launcherInputTop: 20 * uiScale
    readonly property real launcherInputHeight: 34 * uiScale
    readonly property real launcherSearchIconSize: 20 * uiScale
    readonly property real launcherSearchSpacing: 12 * uiScale
    readonly property real launcherAppIconSize: 22 * uiScale
    readonly property real launcherRowHorizontalPadding: 12 * uiScale
    readonly property real launcherRowContentSpacing: 12 * uiScale
    readonly property real launcherRowRadius: 9 * uiScale
    readonly property real launcherIconRadius: 6 * uiScale
    readonly property real launcherSeparatorHeight: Math.max(1, uiScale)
    readonly property real launcherDescriptionWidth: 140 * uiScale
    readonly property real launcherScrollbarWidth: 4 * uiScale
    readonly property real launcherScrollbarSpacing: 10 * uiScale
    readonly property real launcherScrollbarMinHeight: 28 * uiScale
    readonly property real clipboardPreviewSize: 26 * uiScale
    // Expanded clipboard entry: one entry in full in place of the list.
    readonly property real clipboardExpandedHeight: 330 * uiScale
    readonly property real clipboardToolbarHeight: 36 * uiScale
    readonly property real clipboardPanePadding: 12 * uiScale
    readonly property real clipboardPaneFontSize: 12 * uiScale
    readonly property real rowActionSize: 28 * uiScale
    readonly property real clipboardBadgeFontSize: 9 * uiScale
    readonly property real thumbnailBorderWidth: Math.max(1, uiScale)

    // Media player
    readonly property real mediaArtworkSize: 76 * uiScale
    readonly property real mediaArtworkRadius: 12 * uiScale
    readonly property real mediaFallbackIconSize: 22 * uiScale
    readonly property real mediaPlayerBadgeHeight: 14 * uiScale
    readonly property real mediaPlayerBadgeFontSize: 8 * uiScale
    readonly property real mediaContentSpacing: 12 * uiScale
    readonly property real mediaTitleFontSize: 15 * uiScale
    readonly property real mediaArtistFontSize: 12 * uiScale
    readonly property real mediaArtistTopMargin: 2 * uiScale
    readonly property real mediaButtonSize: 30 * uiScale
    readonly property real mediaPrimaryButtonSize: 36 * uiScale
    readonly property real mediaControlHitSize: 40 * uiScale
    readonly property real mediaButtonIconSize: 20 * uiScale
    readonly property real mediaPrimaryIconSize: 18 * uiScale
    readonly property real mediaButtonSpacing: 14 * uiScale
    readonly property real mediaProgressTopMargin: 6 * uiScale
    readonly property real mediaProgressHeight: 4 * uiScale
    readonly property real mediaProgressHitHeight: 14 * uiScale
    readonly property real mediaTimeFontSize: 10 * uiScale
    readonly property real mediaControlsTopMargin: 6 * uiScale
    readonly property real mediaTabHeight: mediaArtworkSize + mediaControlsTopMargin
        + mediaControlHitSize + tabBottomPadding
    readonly property real mediaDisabledOpacity: 0.3

    // Wallpaper switcher
    readonly property real wallpaperCarouselHeight: wallpaperHeight - wallpaperHeaderHeight
    readonly property real wallpaperItemWidth: 148 * uiScale
    readonly property real wallpaperItemHeight: 84 * uiScale
    readonly property real wallpaperThumbnailRadius: 9 * uiScale
    readonly property real wallpaperLabelFontSize: 10 * uiScale

    // Sliders
    readonly property real sliderTrackWidth: 150 * uiScale
    readonly property real sliderHeight: 10 * uiScale
    readonly property real sliderThumbWidth: 10 * uiScale
    readonly property real sliderThumbHeight: 20 * uiScale
    readonly property real sliderThumbBorderWidth: 2 * uiScale
    readonly property real sliderIconSize: 18 * uiScale
    readonly property real sliderSpacing: 8 * uiScale
    readonly property real sliderIconHitSize: 36 * uiScale
    readonly property real sliderWidth: sliderIconSize + sliderSpacing + sliderTrackWidth
    readonly property real mutedSliderOpacity: 0.35
    readonly property real sliderLimitTickWidth: 2 * uiScale
    readonly property real sliderLimitTickOverhang: 3 * uiScale
    readonly property real sliderValueSpacing: 4 * uiScale
    readonly property real sliderValueWidth: 36 * uiScale
    readonly property real sliderValueFontSize: 14 * uiScale
    readonly property real systemControlWidth: sliderWidth + sliderValueSpacing + sliderValueWidth
}
