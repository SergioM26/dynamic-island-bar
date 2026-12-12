pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import "../Components"
import "../Config"
import "../Services"

FocusScope {
    id: root

    required property bool host
    focus: true

    readonly property var wallpapers: WallpaperService.wallpapers
    readonly property var selectedWallpaper: carousel.currentItem
        ? carousel.currentItem.modelData : null

    function selectCurrent(): void {
        const index = wallpapers.findIndex(wallpaper =>
            wallpaper.path === WallpaperService.currentWallpaperPath)
        carousel.currentIndex = index >= 0 ? index : 0
    }

    function applyCurrent(): void {
        if (selectedWallpaper)
            WallpaperService.select(selectedWallpaper.path)
    }

    // At most one step per moveInterval, so a held key or a fast wheel
    // moves evenly instead of retargeting the slide halfway.
    readonly property int moveInterval: 150
    property double lastMoveTime: 0

    function move(offset: int): void {
        if (wallpapers.length === 0)
            return

        const now = Date.now()
        if (now - root.lastMoveTime < root.moveInterval)
            return
        root.lastMoveTime = now

        carousel.currentIndex = (carousel.currentIndex + offset
            + wallpapers.length) % wallpapers.length
    }

    Keys.priority: Keys.BeforeItem
    Keys.onEscapePressed: event => {
        WallpaperService.close()
        event.accepted = true
    }
    Keys.onLeftPressed: event => {
        root.move(-1)
        event.accepted = true
    }
    Keys.onRightPressed: event => {
        root.move(1)
        event.accepted = true
    }
    Keys.onUpPressed: event => {
        root.move(-1)
        event.accepted = true
    }
    Keys.onDownPressed: event => {
        root.move(1)
        event.accepted = true
    }
    // Vim keys, like the tabbed views: h/k back, l/j forward, q closes.
    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier))
            return
        switch (event.key) {
        case Qt.Key_H:
        case Qt.Key_K:
            root.move(-1)
            break
        case Qt.Key_L:
        case Qt.Key_J:
            root.move(1)
            break
        case Qt.Key_Q:
            WallpaperService.close()
            break
        default:
            return
        }
        event.accepted = true
    }
    Keys.onReturnPressed: event => {
        root.applyCurrent()
        event.accepted = true
    }
    Keys.onEnterPressed: event => {
        root.applyCurrent()
        event.accepted = true
    }

    SearchHeader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        mode: "wallpapers"
        searchable: false
    }

    PathView {
        id: carousel
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Theme.wallpaperHeaderHeight
        height: Theme.wallpaperCarouselHeight
        model: root.wallpapers
        pathItemCount: Math.min(5, root.wallpapers.length)
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: Math.round(Theme.morphDuration * 0.6)
        snapMode: PathView.SnapToItem
        dragMargin: Theme.wallpaperItemWidth / 2
        clip: true

        path: Path {
            startX: Theme.wallpaperItemWidth * 0.2
            startY: Theme.wallpaperCarouselHeight / 2
            PathAttribute { name: "itemScale"; value: 0.68 }
            PathAttribute { name: "itemShade"; value: 0.42 }

            PathLine {
                x: carousel.width * 0.28
                y: Theme.wallpaperCarouselHeight / 2
            }
            PathAttribute { name: "itemScale"; value: 0.84 }
            PathAttribute { name: "itemShade"; value: 0.16 }

            PathLine {
                x: carousel.width * 0.5
                y: Theme.wallpaperCarouselHeight / 2
            }
            PathAttribute { name: "itemScale"; value: 1 }
            PathAttribute { name: "itemShade"; value: 0 }

            PathLine {
                x: carousel.width * 0.72
                y: Theme.wallpaperCarouselHeight / 2
            }
            PathAttribute { name: "itemScale"; value: 0.84 }
            PathAttribute { name: "itemShade"; value: 0.16 }

            PathLine {
                x: carousel.width - Theme.wallpaperItemWidth * 0.2
                y: Theme.wallpaperCarouselHeight / 2
            }
            PathAttribute { name: "itemScale"; value: 0.68 }
            PathAttribute { name: "itemShade"; value: 0.42 }
        }

        delegate: Item {
            id: card
            required property var modelData
            required property int index
            readonly property bool selected: PathView.isCurrentItem
            readonly property real pathScale: PathView.itemScale ?? 1
            readonly property real shade: PathView.itemShade ?? 0

            width: Theme.wallpaperItemWidth
            height: Theme.wallpaperItemHeight
            scale: pathScale
            z: Math.round(pathScale * 100)
                + (cardHover.hovered && !selected ? 8 : 0)

            ClippingRectangle {
                id: thumbnail
                anchors.fill: parent
                radius: Theme.wallpaperThumbnailRadius
                color: Theme.placeholderColor
                scale: cardTap.pressed ? 0.98 : 1

                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.pressDuration
                        easing.type: Easing.OutCubic
                    }
                }

                transform: Translate {
                    y: cardHover.hovered && !card.selected
                        ? -2 * Theme.uiScale : 0

                    Behavior on y {
                        NumberAnimation {
                            duration: Theme.contentTransitionDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Image {
                    anchors.fill: parent
                    source: card.modelData.url
                    sourceSize.width: Math.round(thumbnail.width * 1.5)
                    sourceSize.height: Math.round(thumbnail.height * 1.5)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.surfaceColor
                    opacity: Math.max(0, card.shade
                        - (cardHover.hovered ? 0.08 : 0))

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.contentTransitionDuration }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.primaryFillColor
                    opacity: cardHover.hovered ? 0.1 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.contentTransitionDuration }
                    }
                }
            }

            // The wallpaper you have now, apart from the one you are looking at.
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: thumbnail.bottom
                anchors.topMargin: 5 * Theme.uiScale
                width: 5 * Theme.uiScale
                height: width
                radius: width / 2
                color: Theme.accentColor
                visible: card.modelData.path === WallpaperService.currentWallpaperPath
            }

            HoverHandler {
                id: cardHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                id: cardTap
                onTapped: {
                    if (card.selected)
                        root.applyCurrent()
                    else
                        carousel.currentIndex = card.index
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: WallpaperService.loading
                ? "Loading wallpapers…"
                : WallpaperService.errorMessage
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.wallpaperLabelFontSize
            visible: root.wallpapers.length === 0
        }

    }

    // Mouse wheel: one wallpaper per notch (120 units).
    // Touchpad: one wallpaper per swipe. Its deltas are small and keep
    // coming as momentum after the fingers lift, so after a step the rest of
    // the swipe is ignored until the touchpad has been still for a moment.
    // A layer over the carousel takes the wheel, since the PathView keeps it
    // from handlers below; clicks and hover pass through to the cards.
    property real wheelRemainder: 0
    property bool swipeUsed: false

    Timer {
        id: swipeEnd
        interval: 180
        onTriggered: {
            root.swipeUsed = false
            root.wheelRemainder = 0
        }
    }

    MouseArea {
        anchors.fill: carousel
        z: 10
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            wheel.accepted = true
            const vertical = Math.abs(wheel.angleDelta.y) >= Math.abs(wheel.angleDelta.x)
            const delta = vertical ? wheel.angleDelta.y : -wheel.angleDelta.x
            if (delta === 0)
                return

            const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0
                || Math.abs(delta) % 120 !== 0
            if (!touchpad) {
                root.move(delta > 0 ? -1 : 1)
                return
            }

            swipeEnd.restart()
            if (root.swipeUsed)
                return
            // A change of direction starts over.
            if (root.wheelRemainder !== 0 && Math.sign(delta) !== Math.sign(root.wheelRemainder))
                root.wheelRemainder = 0
            root.wheelRemainder += delta
            if (Math.abs(root.wheelRemainder) >= 60) {
                root.lastMoveTime = 0
                root.move(root.wheelRemainder > 0 ? -1 : 1)
                root.swipeUsed = true
                root.wheelRemainder = 0
            }
        }
    }

    onWallpapersChanged: selectCurrent()

    function opened(): void {
        if (WallpaperService.visible && root.host) {
            WallpaperService.applyToAll = true
            root.selectCurrent()
            Qt.callLater(root.forceActiveFocus)
        }
    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: opened()

    Connections {
        target: WallpaperService

        function onVisibleChanged(): void {
            root.opened()
        }

        function onCurrentWallpaperPathChanged(): void {
            if (WallpaperService.visible && root.host)
                root.selectCurrent()
        }
    }
}
