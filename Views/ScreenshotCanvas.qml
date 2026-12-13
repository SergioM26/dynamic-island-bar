import QtQuick
import "../Config"
import "../Services"

// One monitor's frozen image while a screenshot is chosen. Everything but the
// part that would be captured is dimmed: the dragged region, the window under
// the pointer, or the whole screen under the pointer. The shot is cut from
// the frozen image, so the island and the dimming never end up in it.
Item {
    id: root

    required property string screenName

    readonly property string mode: ScreenshotService.mode
    readonly property string source: ScreenshotService.frozen[screenName] ?? ""
    readonly property var monitor: ScreenshotService.monitors[screenName]
        ?? ({ x: 0, y: 0, scale: 1 })

    // Region being dragged, in this screen's coordinates.
    property point dragStart: Qt.point(0, 0)
    property bool dragging: false
    property rect dragArea: Qt.rect(0, 0, 0, 0)
    property bool capturing: false

    // The part that would be captured, or an empty rect for none.
    readonly property rect hole: {
        if (mode === "region")
            return dragging ? dragArea : Qt.rect(0, 0, 0, 0)
        if (!pointer.containsMouse)
            return Qt.rect(0, 0, 0, 0)
        if (mode === "screen")
            return Qt.rect(0, 0, width, height)

        const window = ScreenshotService.windowAt(monitor.x + pointer.mouseX,
            monitor.y + pointer.mouseY)
        if (!window)
            return Qt.rect(0, 0, 0, 0)
        const left = Math.max(0, window.x - monitor.x)
        const top = Math.max(0, window.y - monitor.y)
        const right = Math.min(width, window.x - monitor.x + window.width)
        const bottom = Math.min(height, window.y - monitor.y + window.height)
        return Qt.rect(left, top, Math.max(0, right - left), Math.max(0, bottom - top))
    }
    readonly property bool hasHole: hole.width > 0 && hole.height > 0

    function captureHole(): void {
        if (!hasHole || capturing)
            return

        capturing = true
        const area = Qt.rect(Math.round(hole.x), Math.round(hole.y),
            Math.round(hole.width), Math.round(hole.height))
        cropper.area = area
        const scale = monitor.scale || 1
        cropper.grabToImage(result => {
            const path = ScreenshotService.fileName()
            if (result.saveToFile(path))
                ScreenshotService.saved(path)
            else
                console.warn("Screenshot: could not write", path)
        }, Qt.size(Math.round(area.width * scale), Math.round(area.height * scale)))
    }

    // Cuts the shot: the frozen image, shifted so the area starts at 0, 0.
    // Kept behind the visible image, so it is never seen.
    Item {
        id: cropper
        property rect area: Qt.rect(0, 0, 1, 1)
        x: 0
        y: 0
        width: area.width
        height: area.height
        clip: true

        Image {
            x: -cropper.area.x
            y: -cropper.area.y
            width: root.width
            height: root.height
            source: root.source.length > 0 ? "file://" + root.source : ""
            cache: false
            smooth: true
        }
    }

    Image {
        id: frozenImage
        anchors.fill: parent
        source: root.source.length > 0 ? "file://" + root.source : ""
        cache: false
        smooth: true
    }

    // The dimming around the hole, faded in so the freeze itself is seamless.
    Item {
        id: dimming
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.detailTransitionDuration; easing.type: Easing.OutCubic }
        }

        Rectangle {
            visible: !root.hasHole
            anchors.fill: parent
            color: Theme.screenshotDimColor
        }

        Rectangle {
            visible: root.hasHole
            x: 0; y: 0
            width: parent.width
            height: root.hole.y
            color: Theme.screenshotDimColor
        }

        Rectangle {
            visible: root.hasHole
            x: 0
            y: root.hole.y + root.hole.height
            width: parent.width
            height: parent.height - y
            color: Theme.screenshotDimColor
        }

        Rectangle {
            visible: root.hasHole
            x: 0
            y: root.hole.y
            width: root.hole.x
            height: root.hole.height
            color: Theme.screenshotDimColor
        }

        Rectangle {
            visible: root.hasHole
            x: root.hole.x + root.hole.width
            y: root.hole.y
            width: parent.width - x
            height: root.hole.height
            color: Theme.screenshotDimColor
        }

        // The outline sits just outside the hole, so it never covers what is
        // captured.
        Rectangle {
            visible: root.hasHole
            x: root.hole.x - border.width
            y: root.hole.y - border.width
            width: root.hole.width + border.width * 2
            height: root.hole.height + border.width * 2
            color: "transparent"
            border.width: Theme.screenshotOutlineWidth
            border.color: Theme.screenshotOutlineColor
        }

        // Size of the dragged region.
        Rectangle {
            visible: root.mode === "region" && root.hasHole
            readonly property bool below:
                root.hole.y + root.hole.height + height + 12 < root.height
            x: Math.max(8, Math.min(root.width - width - 8,
                root.hole.x + root.hole.width - width))
            y: below ? root.hole.y + root.hole.height + 8
                : Math.max(8, root.hole.y - height - 8)
            width: sizeLabel.implicitWidth + 16 * Theme.uiScale
            height: 24 * Theme.uiScale
            radius: height / 2
            color: Theme.screenshotLabelColor

            Text {
                id: sizeLabel
                anchors.centerIn: parent
                text: `${Math.round(root.hole.width * (root.monitor.scale || 1))} × ${Math.round(root.hole.height * (root.monitor.scale || 1))}`
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.screenshotLabelFontSize
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                ScreenshotService.close()
                return
            }
            if (root.mode === "region") {
                root.dragStart = Qt.point(mouse.x, mouse.y)
                root.dragArea = Qt.rect(mouse.x, mouse.y, 0, 0)
            }
        }

        onPositionChanged: mouse => {
            if (root.mode !== "region" || !pressed)
                return

            const x = Math.max(0, Math.min(root.width, mouse.x))
            const y = Math.max(0, Math.min(root.height, mouse.y))
            root.dragArea = Qt.rect(Math.min(root.dragStart.x, x), Math.min(root.dragStart.y, y),
                Math.abs(x - root.dragStart.x), Math.abs(y - root.dragStart.y))
            if (!root.dragging && (root.dragArea.width > 3 || root.dragArea.height > 3)) {
                root.dragging = true
                ScreenshotService.selecting = true
            }
        }

        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton)
                return

            if (root.mode === "region") {
                if (root.dragging && root.dragArea.width >= 2 && root.dragArea.height >= 2)
                    root.captureHole()
                else {
                    root.dragging = false
                    ScreenshotService.selecting = false
                }
                return
            }
            root.captureHole()
        }
    }

    Connections {
        target: ScreenshotService

        // Enter from the island: the window or screen under the pointer.
        function onConfirmRequested() {
            if (root.mode !== "region" && pointer.containsMouse)
                root.captureHole()
        }

        function onModeChanged() {
            root.dragging = false
        }
    }
}
