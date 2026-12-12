pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../Components"
import "../Config"
import "../Controls"
import "../Services"

FocusScope {
    id: root

    required property bool host
    property real marqueeProgress: 0
    readonly property var player: MediaService.player
    readonly property bool hasPlayer: player !== null
    readonly property bool marqueeNeeded:
        title.overflowing || subtitleText.overflowing
    readonly property string subtitle: {
        if (!root.hasPlayer)
            return "Open a compatible media player"

        const artist = root.player.trackArtist
        const album = root.player.trackAlbum
        if (artist.length > 0 && album.length > 0 && artist !== album)
            return artist + " · " + album

        return artist || album || "Unknown artist"
    }

    function takeFocus(): void {
        if (host && MediaService.visible)
            mediaControls.forceActiveFocus()
    }

    function formatTime(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const minutes = Math.floor(total / 60)
        const rest = total % 60
        return minutes + ":" + (rest < 10 ? "0" : "") + rest
    }

    readonly property bool hasProgress: hasPlayer
        && player.positionSupported && player.lengthSupported && player.length > 0
    readonly property real progress: hasProgress
        ? Math.max(0, Math.min(1, player.position / player.length)) : 0

    // MPRIS does not stream the position; ask for it while it is shown.
    Timer {
        interval: 1000
        repeat: true
        running: root.host && MediaService.visible && root.hasPlayer
            && root.player.isPlaying
        onTriggered: root.player.positionChanged()
    }

    Item {
        id: contentRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        height: Theme.mediaArtworkSize

        Item {
            id: artworkFrame
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.mediaArtworkSize
            height: width

            Rectangle {
                anchors.fill: parent
                radius: Theme.mediaArtworkRadius
                color: Theme.placeholderColor
            }

            Rectangle {
                id: artworkMask
                anchors.fill: parent
                radius: Theme.mediaArtworkRadius
                color: "white"
                visible: false
                layer.enabled: true
            }

            Image {
                id: artwork
                anchors.fill: parent
                source: root.host && root.hasPlayer
                    ? root.player.trackArtUrl : ""
                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                mipmap: true
                visible: status === Image.Ready
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: artworkMask
                }
            }

            ColorizedIcon {
                anchors.centerIn: parent
                width: Theme.mediaFallbackIconSize
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/lucide/music.svg")
                color: Theme.secondaryTextColor
                visible: artwork.status !== Image.Ready
            }

            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 4 * Theme.uiScale
                width: playerBadgeLabel.implicitWidth + 8 * Theme.uiScale
                height: Theme.mediaPlayerBadgeHeight
                radius: height / 2
                color: "#cc000000"
                opacity: MediaService.playerCount > 1 ? 1 : 0

                Text {
                    id: playerBadgeLabel
                    anchors.centerIn: parent
                    text: (MediaService.selectedIndex + 1)
                        + "/" + MediaService.playerCount
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.mediaPlayerBadgeFontSize
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }

            HoverHandler {
                enabled: MediaService.playerCount > 1
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: MediaService.playerCount > 1
                onTapped: MediaService.selectOffset(1)
            }
        }

        Item {
            id: details
            anchors.left: artworkFrame.right
            anchors.leftMargin: Theme.mediaContentSpacing
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: childrenRect.height

            MarqueeText {
                id: title
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                text: root.hasPlayer
                    ? (root.player.trackTitle || "Unknown title")
                    : "Nothing is playing"
                color: Theme.primaryTextColor
                fontFamily: Theme.displayFontFamily
                fontPixelSize: Theme.mediaTitleFontSize
                fontBold: true
                animationEnabled: root.host && MediaService.visible
                synchronizedProgress: root.marqueeProgress
            }

            MarqueeText {
                id: subtitleText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: title.bottom
                anchors.topMargin: Theme.mediaArtistTopMargin
                text: root.subtitle
                color: Theme.secondaryTextColor
                fontFamily: Theme.displayFontFamily
                fontPixelSize: Theme.mediaArtistFontSize
                animationEnabled: root.host && MediaService.visible
                synchronizedProgress: root.marqueeProgress
            }

            // Progress: click to seek when the player allows it.
            Item {
                id: progressBar
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: subtitleText.bottom
                anchors.topMargin: Theme.mediaProgressTopMargin
                height: Theme.mediaProgressHitHeight
                opacity: root.hasProgress ? 1 : 0.4

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.mediaProgressHeight
                    radius: height / 2
                    color: Theme.controlTrackColor

                    Rectangle {
                        width: parent.width * root.progress
                        height: parent.height
                        radius: parent.radius
                        color: Theme.accentColor

                        Behavior on width {
                            enabled: !seekArea.pressed
                            NumberAnimation { duration: 950 }
                        }
                    }
                }

                MouseArea {
                    id: seekArea
                    anchors.fill: parent
                    enabled: root.hasProgress && root.player.canSeek
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        root.player.position = root.player.length
                            * Math.max(0, Math.min(1, mouse.x / width))
                    }
                }
            }

            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: progressBar.bottom
                height: elapsed.implicitHeight
                visible: root.hasProgress

                Text {
                    id: elapsed
                    anchors.left: parent.left
                    text: root.formatTime(root.player?.position ?? 0)
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.mediaTimeFontSize
                    font.features: { "tnum": 1 }
                }

                Text {
                    anchors.right: parent.right
                    text: root.formatTime(root.player?.length ?? 0)
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.mediaTimeFontSize
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    MediaControls {
        id: mediaControls
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: contentRow.bottom
        anchors.topMargin: Theme.mediaControlsTopMargin
        width: implicitWidth
        height: implicitHeight
        player: root.player
        onCancelRequested: MediaService.close()
    }

    // Wheel or touchpad: switch players, one per notch or swipe.
    WheelArea {
        anchors.fill: parent
        enabled: MediaService.playerCount > 1
        onStepped: direction => MediaService.selectOffset(-direction)
    }

    SequentialAnimation {
        id: synchronizedMarquee
        running: root.host && MediaService.visible && root.marqueeNeeded
        loops: Animation.Infinite

        PauseAnimation { duration: 900 }

        NumberAnimation {
            target: root
            property: "marqueeProgress"
            from: 0
            to: 1
            duration: Math.max(450,
                Math.max(title.overflowDistance, subtitleText.overflowDistance)
                    / Math.max(1, 32 * Theme.uiScale) * 1000)
            easing.type: Easing.InOutSine
        }

        PauseAnimation { duration: 900 }

        NumberAnimation {
            target: root
            property: "marqueeProgress"
            from: 1
            to: 0
            duration: Math.max(350,
                Math.max(title.overflowDistance, subtitleText.overflowDistance)
                    / Math.max(1, 32 * Theme.uiScale) * 650)
            easing.type: Easing.InOutSine
        }
    }

    function opened(): void {
        root.marqueeProgress = 0
        if (MediaService.visible)
            Qt.callLater(root.takeFocus)
    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: opened()

    Connections {
        target: MediaService

        function onVisibleChanged() {
            root.opened()
        }

        function onSelectedIndexChanged() {
            if (MediaService.visible)
                Qt.callLater(root.takeFocus)
        }
    }
}
