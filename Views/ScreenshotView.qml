import QtQuick
import "../Components"
import "../Controls"
import "../Config"
import "../Services"

// The island during a screenshot: Region, Window, and Screen, then the shot
// itself for a moment once it is copied.
FocusScope {
    id: root

    focus: true

    readonly property var options: [
        { label: "Region", icon: Qt.resolvedUrl("../Assets/Icons/lucide/square-dashed.svg") },
        { label: "Window", icon: Qt.resolvedUrl("../Assets/Icons/lucide/app-window.svg") },
        { label: "Screen", icon: Qt.resolvedUrl("../Assets/Icons/lucide/monitor.svg") }
    ]

    function opened(): void {
        if (ScreenshotService.visible)
            Qt.callLater(root.forceActiveFocus)
    }

    Component.onCompleted: opened()

    Connections {
        target: ScreenshotService

        function onVisibleChanged() {
            root.opened()
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Escape:
        case Qt.Key_Q:
            ScreenshotService.close()
            break
        case Qt.Key_H:
        case Qt.Key_Left:
        case Qt.Key_Backtab:
            ScreenshotService.shiftMode(-1)
            break
        case Qt.Key_L:
        case Qt.Key_Right:
        case Qt.Key_Tab:
            ScreenshotService.shiftMode(1)
            break
        case Qt.Key_1:
        case Qt.Key_2:
        case Qt.Key_3:
            ScreenshotService.setMode(ScreenshotService.modes[event.key - Qt.Key_1])
            break
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            ScreenshotService.confirmRequested()
            break
        default:
            return
        }
        event.accepted = true
    }

    SegmentedControl {
        anchors.fill: parent
        anchors.margins: Theme.screenshotStripPadding
        opacity: ScreenshotService.done ? 0 : 1
        visible: opacity > 0
        options: root.options
        currentIndex: ScreenshotService.modes.indexOf(ScreenshotService.mode)
        onSelected: index => ScreenshotService.setMode(ScreenshotService.modes[index])

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }
    }

    // The shot, once it is saved and copied.
    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.screenshotStripPadding + 2 * Theme.uiScale
        spacing: 12 * Theme.uiScale
        opacity: ScreenshotService.done ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.contentTransitionDuration }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.screenshotThumbnailWidth
            height: Theme.screenshotThumbnailHeight
            radius: 8 * Theme.uiScale
            color: Theme.segmentTrackColor
            clip: true

            Image {
                anchors.fill: parent
                anchors.margins: 1
                source: ScreenshotService.done && ScreenshotService.lastFile.length > 0
                    ? "file://" + ScreenshotService.lastFile : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                sourceSize: Qt.size(width * 2, height * 2)
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1 * Theme.uiScale

            Text {
                text: "Screenshot copied"
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabTitleFontSize
                font.weight: Font.DemiBold
            }

            Text {
                text: "Saved to " + ScreenshotService.saveDirectory.split("/").pop()
                color: Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize
            }
        }
    }
}
