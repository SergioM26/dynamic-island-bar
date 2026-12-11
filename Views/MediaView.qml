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

    Item {
        id: contentRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Theme.mediaHorizontalPadding
        anchors.rightMargin: Theme.mediaHorizontalPadding
        anchors.topMargin: Theme.mediaVerticalPadding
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
                opacity: artworkHover.hovered
                    && MediaService.playerCount > 1 ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.contentTransitionDuration
                    }
                }

                Text {
                    id: playerBadgeLabel
                    anchors.centerIn: parent
                    text: (MediaService.selectedIndex + 1)
                        + "/" + MediaService.playerCount
                    color: Theme.primaryTextColor
                    font.family: Theme.dataFontFamily
                    font.pixelSize: Theme.mediaPlayerBadgeFontSize
                }
            }

            HoverHandler {
                id: artworkHover
                enabled: MediaService.playerCount > 1
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: MediaService.playerCount > 1
                onTapped: MediaService.selectOffset(1)
            }
        }

        MediaControls {
            id: mediaControls
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            height: implicitHeight
            player: root.player
            onCancelRequested: MediaService.close()
        }

        Item {
            id: details
            anchors.left: artworkFrame.right
            anchors.leftMargin: Theme.mediaContentSpacing
            anchors.right: mediaControls.left
            anchors.rightMargin: Theme.mediaContentSpacing
            anchors.verticalCenter: parent.verticalCenter
            height: title.implicitHeight + subtitleText.implicitHeight
                + Theme.mediaArtistTopMargin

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
                fontFamily: Theme.bodyFontFamily
                fontPixelSize: Theme.mediaArtistFontSize
                animationEnabled: root.host && MediaService.visible
                synchronizedProgress: root.marqueeProgress
            }
        }
    }

    WheelHandler {
        enabled: MediaService.playerCount > 1
        onWheel: event => {
            MediaService.selectOffset(event.angleDelta.y > 0 ? -1 : 1)
            event.accepted = true
        }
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
