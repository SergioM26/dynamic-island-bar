import QtQuick
import Quickshell
import Quickshell.Io
import "../Components"
import "../Config"
import "../Services"

FocusScope {
    id: root

    required property bool host
    property int selectedIndex: 0
    property string query: searchHeader.text.trim().toLowerCase()
    readonly property var results: {
        const needle = root.query
        if (needle.length === 0)
            return ClipboardService.entries

        return ClipboardService.entries.filter(entry =>
            entry.display.toLowerCase().includes(needle))
    }

    function selectOffset(offset: int): void {
        if (results.length === 0)
            return

        selectedIndex = (selectedIndex + offset + results.length) % results.length
        resultsList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function copySelected(): void {
        if (results.length > 0)
            ClipboardService.copy(results[selectedIndex])
    }

    function removeSelected(): void {
        if (results.length > 0)
            ClipboardService.remove(results[selectedIndex])
    }

    function reset(): void {
        searchHeader.clear()
        selectedIndex = 0
        updateResultCount()
        resultsList.positionViewAtBeginning()
        Qt.callLater(searchHeader.focusField)
    }

    function updateResultCount(): void {
        if (host && ClipboardService.visible)
            ClipboardService.resultCount = results.length
    }

    SearchHeader {
        id: searchHeader
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        mode: "clipboard"
        placeholder: "Search clipboard"
        counter: root.query.length > 0
            ? root.results.length + " of " + ClipboardService.entries.length
            : ClipboardService.entries.length + " items"
        onEscapePressed: ClipboardService.close()
        onMovePressed: offset => root.selectOffset(offset)
        onAcceptPressed: root.copySelected()
        onDeletePressed: root.removeSelected()
        searchable: !ClipboardService.expanded
        onPreviewPressed: root.expand()
        onTextChanged: {
            root.selectedIndex = 0
            Qt.callLater(root.updateResultCount)
            Qt.callLater(() => resultsList.positionViewAtBeginning())
        }
    }

    ListView {
        id: resultsList
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: searchHeader.bottom
        anchors.bottom: parent.bottom
        visible: !ClipboardService.expanded
        anchors.leftMargin: Theme.tabsHorizontalPadding - Theme.rowFocusInset
        anchors.rightMargin: Theme.tabsHorizontalPadding - Theme.rowFocusInset
        anchors.topMargin: Theme.launcherListTopPadding
        anchors.bottomMargin: Theme.launcherBottomPadding
        model: root.results
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: root.selectedIndex

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            property string thumbnailSource: ""
            readonly property string thumbnailDirectory:
                Quickshell.cacheDir + "/clipboard-thumbnails"
            readonly property string thumbnailPath:
                thumbnailDirectory + "/" + modelData.id + ".png"

            width: resultsList.width - (scrollbar.visible ? Theme.launcherScrollbarSpacing : 0)
            height: Theme.launcherRowHeight
            radius: Theme.barButtonRadius
            color: rowTap.pressed && !expandButton.containsMouse
                ? Theme.segmentSelectionColor
                : root.selectedIndex === index
                    ? Theme.barButtonHoverColor : "transparent"

            Item {
                id: entryPreview
                anchors.left: parent.left
                anchors.leftMargin: Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.clipboardPreviewSize
                height: Theme.clipboardPreviewSize

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.launcherIconRadius
                    color: Theme.segmentTrackColor
                    visible: !row.modelData.binary

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: Theme.barIconSize - 2 * Theme.uiScale
                        height: width
                        source: Qt.resolvedUrl("../Assets/Icons/status/text.svg")
                        color: Theme.statusIconColor
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.launcherIconRadius
                    color: Theme.segmentTrackColor
                    border.width: Theme.thumbnailBorderWidth
                    border.color: Theme.thumbnailBorderColor
                    clip: true
                    visible: row.modelData.binary

                    Image {
                        anchors.fill: parent
                        source: row.thumbnailSource
                        // Decoded off the UI thread, at the size shown.
                        sourceSize.width: Math.round(Theme.clipboardPreviewSize * 2)
                        sourceSize.height: Math.round(Theme.clipboardPreviewSize * 2)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: false
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: Theme.barIconSize - 2 * Theme.uiScale
                        height: width
                        source: Qt.resolvedUrl("../Assets/Icons/status/image.svg")
                        color: Theme.statusIconColor
                        visible: row.thumbnailSource.length === 0
                    }
                }
            }

            Text {
                anchors.left: entryPreview.right
                anchors.leftMargin: Theme.launcherRowContentSpacing
                anchors.right: expandButton.left
                anchors.rightMargin: 6 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.display
                // Entries copied from web pages are HTML; show it as text.
                textFormat: Text.PlainText
                color: row.modelData.binary
                    ? Theme.secondaryTextColor
                    : Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.weight: Font.Medium
                font.pixelSize: Theme.launcherRowFontSize
                elide: Text.ElideRight
            }

            // Shows this entry in full, in place of the list.
            MouseArea {
                id: expandButton
                anchors.right: parent.right
                anchors.rightMargin: (Theme.launcherRowHeight - height) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.rowActionSize
                height: width
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                opacity: root.selectedIndex === row.index ? 1 : 0
                onClicked: {
                    root.selectedIndex = row.index
                    root.expand()
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.barButtonRadius
                    color: Theme.segmentSelectionColor
                    opacity: expandButton.containsMouse ? 1 : 0
                }

                ColorizedIcon {
                    anchors.centerIn: parent
                    width: Theme.barIconSize - 2 * Theme.uiScale
                    height: width
                    source: Qt.resolvedUrl("../Assets/Icons/status/maximize.svg")
                    color: expandButton.containsMouse ? Theme.accentColor : Theme.statusIconColor
                }
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: {
                    if (hovered)
                        root.selectedIndex = row.index
                }
            }

            TapHandler {
                id: rowTap
                onTapped: {
                    if (expandButton.containsMouse)
                        return
                    root.selectedIndex = row.index
                    root.copySelected()
                }
            }

            Process {
                id: thumbnailProcess

                onExited: (exitCode, exitStatus) => {
                    if (exitCode === 0)
                        row.thumbnailSource = "file://" + row.thumbnailPath
                            + "?entry=" + row.modelData.id
                }
            }

            Component.onCompleted: {
                if (row.modelData.binary) {
                    thumbnailProcess.exec([
                        "sh", "-c",
                        root.decodeImageScript,
                        "cliphist-thumbnail", row.thumbnailDirectory,
                        row.thumbnailPath, row.modelData.id
                    ])
                }
            }

            Behavior on color {
                ColorAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        Text {
            anchors.centerIn: parent
            text: ClipboardService.loading
                ? "Loading clipboard…"
                : "No clipboard entries found"
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.launcherRowFontSize
            visible: root.results.length === 0
        }

        Rectangle {
            id: scrollbar
            anchors.right: parent.right
            anchors.top: parent.top
            width: Theme.launcherScrollbarWidth
            height: parent.height
            color: "transparent"
            visible: resultsList.contentHeight > resultsList.height

            Rectangle {
                anchors.right: parent.right
                y: resultsList.contentHeight <= resultsList.height
                    ? 0
                    : resultsList.contentY
                        / (resultsList.contentHeight - resultsList.height)
                        * (parent.height - height)
                width: parent.width
                height: Math.max(
                    Theme.launcherScrollbarMinHeight,
                    parent.height * parent.height / resultsList.contentHeight
                )
                radius: width / 2
                color: Theme.segmentSelectionColor
            }
        }
    }

    // The selected entry in full: all of its text, or the image at a size you
    // can read. Decoded on demand, shortly after the selection settles.
    readonly property var selectedEntry: results.length > 0
        ? results[Math.min(selectedIndex, results.length - 1)] : null
    readonly property string cacheDirectory: Quickshell.cacheDir + "/clipboard-thumbnails"
    // Decodes an image entry into the cache. It is written to a temporary
    // file and renamed, so the row thumbnail and the preview, which may
    // decode the same entry at once, never read a half-written file.
    readonly property string decodeImageScript:
        "mkdir -p \"$1\" && if [ ! -s \"$2\" ]; then "
        + "tmp=$(mktemp \"$2.XXXXXX\") && cliphist decode \"$3\" > \"$tmp\" "
        + "&& mv -f \"$tmp\" \"$2\" || { rm -f \"$tmp\"; exit 1; }; fi"
    // What the pane shows. Swapped in one step once the new entry is
    // decoded, so the pane never flashes a half-loaded entry.
    property var shownEntry: null
    property string previewText: ""
    property string previewImage: ""
    property string previewId: ""
    readonly property int previewLines: previewText.length === 0 ? 0
        : previewText.replace(/\n$/, "").split("\n").length

    function expand(): void {
        if (!root.selectedEntry)
            return
        root.contentShown = root.shownEntry !== null
            && root.shownEntry.id === root.selectedEntry.id
        ClipboardService.expanded = true
        root.loadPreview()
        Qt.callLater(expandedView.forceActiveFocus)
    }

    function collapse(): void {
        ClipboardService.expanded = false
        resultsList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
        Qt.callLater(searchHeader.focusField)
    }

    function showPreview(entry: var, text: string, image: string): void {
        root.previewText = text
        root.previewImage = image
        root.shownEntry = entry
        root.contentShown = true
        textFlick.contentY = 0
    }

    // Loaded ahead while the list is shown, so expanding is instant.
    onSelectedEntryChanged: previewDelay.restart()

    // Images are decoded in the background at the pane's size; the pane
    // switches to them only once they are ready.
    readonly property size previewDecodeSize: Qt.size(
        Math.round(Theme.launcherWidth * 2), Math.round(Theme.clipboardExpandedHeight * 2))
    property bool contentShown: false

    function preloadImage(entry: var, url: string): void {
        imagePreloader.entry = entry
        // Already loaded (back on an entry seen a moment ago): the source does
        // not change, so no status change would come; show it now.
        if (imagePreloader.source.toString() === url
                && imagePreloader.status === Image.Ready) {
            root.showPreview(entry, "", url)
            return
        }
        imagePreloader.source = url
    }

    Image {
        id: imagePreloader
        property var entry: null
        visible: false
        asynchronous: true
        cache: true
        sourceSize: root.previewDecodeSize
        onStatusChanged: {
            if (!entry || entry.id !== root.previewId)
                return
            if (status === Image.Ready)
                root.showPreview(entry, "", source.toString())
            else if (status === Image.Error)
                root.showPreview(entry, "", "")
        }
    }

    Timer {
        id: previewDelay
        onTriggered: root.loadPreview()
        interval: 120
    }

    function loadPreview(): void {
        const entry = root.selectedEntry
        if (!entry || entry.id === root.previewId)
            return

        root.previewId = entry.id
        textProcess.running = false
        imageProcess.running = false

        if (entry.binary) {
            const path = root.cacheDirectory + "/" + entry.id + ".png"
            imageProcess.entryId = entry.id
            imageProcess.entry = entry
            imageProcess.exec([
                "sh", "-c",
                root.decodeImageScript,
                "cliphist-preview", root.cacheDirectory, path, entry.id
            ])
        } else {
            textProcess.entryId = entry.id
            textProcess.entry = entry
            textProcess.exec([
                "sh", "-c", "cliphist decode \"$1\" | head -c 20000",
                "cliphist-preview", entry.id
            ])
        }
    }

    Process {
        id: textProcess
        property string entryId: ""
        property var entry: null
        stdout: StdioCollector {
            onStreamFinished: {
                if (textProcess.entryId === root.previewId)
                    root.showPreview(textProcess.entry, text, "")
            }
        }
    }

    Process {
        id: imageProcess
        property string entryId: ""
        property var entry: null
        onExited: (exitCode, exitStatus) => {
            if (imageProcess.entryId !== root.previewId)
                return
            if (exitCode !== 0) {
                root.showPreview(imageProcess.entry, "", "")
                return
            }
            root.preloadImage(imageProcess.entry, "file://" + root.cacheDirectory + "/"
                + imageProcess.entryId + ".png?preview=" + imageProcess.entryId)
        }
    }

    // One entry in full: the whole text, or the picture as large as fits.
    FocusScope {
        id: expandedView
        visible: ClipboardService.expanded
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: searchHeader.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        anchors.bottomMargin: Theme.launcherBottomPadding

        Keys.onPressed: event => {
            const scrollStep = 40 * Theme.uiScale
            const maxY = Math.max(0, textFlick.contentHeight - textFlick.height)
            switch (event.key) {
            case Qt.Key_Escape:
            case Qt.Key_H:
            case Qt.Key_Space:
            case Qt.Key_Backspace:
                root.collapse()
                break
            case Qt.Key_P:
                if (event.modifiers & Qt.ControlModifier)
                    root.collapse()
                else
                    return
                break
            case Qt.Key_Q:
                ClipboardService.close()
                break
            case Qt.Key_J:
                textFlick.contentY = Math.min(maxY, textFlick.contentY + scrollStep)
                break
            case Qt.Key_K:
                textFlick.contentY = Math.max(0, textFlick.contentY - scrollStep)
                break
            case Qt.Key_Down:
                root.selectOffset(1)
                break
            case Qt.Key_Up:
                root.selectOffset(-1)
                break
            case Qt.Key_Return:
            case Qt.Key_Enter:
                root.copySelected()
                break
            default:
                return
            }
            event.accepted = true
        }

        // Back · what it is · Copy
        Item {
            id: toolbar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Theme.clipboardToolbarHeight

            ToolbarButton {
                id: backButton
                anchors.left: parent.left
                anchors.leftMargin: -Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                icon: "arrow-left"
                label: "Back"
                onActivated: root.collapse()
            }

            Text {
                anchors.left: backButton.right
                anchors.right: copyButton.left
                anchors.margins: 8 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: !root.shownEntry ? ""
                    : root.shownEntry.binary ? root.shownEntry.display
                    : root.previewLines + (root.previewLines === 1 ? " line" : " lines")
                        + " · " + root.previewText.length.toLocaleString(Qt.locale("en_US"), "f", 0)
                        + " characters"
                color: Theme.disabledIconColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabCaptionFontSize
                elide: Text.ElideRight
            }

            ToolbarButton {
                id: copyButton
                anchors.right: parent.right
                anchors.rightMargin: -Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                icon: "copy"
                label: "Copy"
                onActivated: root.copySelected()
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: toolbar.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: 4 * Theme.uiScale
            radius: Theme.segmentRadius
            color: Theme.segmentTrackColor
            clip: true

            Item {
                anchors.fill: parent
                opacity: root.contentShown ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.contentTransitionDuration }
                }

                Flickable {
                    id: textFlick
                    visible: root.shownEntry !== null && !root.shownEntry.binary
                    anchors.fill: parent
                    anchors.margins: Theme.clipboardPanePadding
                    contentWidth: width
                    contentHeight: previewBody.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Text {
                        id: previewBody
                        width: textFlick.width
                        text: root.previewText
                        textFormat: Text.PlainText
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        color: Theme.primaryTextColor
                        font.family: Theme.dataFontFamily
                        font.pixelSize: Theme.clipboardPaneFontSize
                        lineHeight: 1.15
                    }
                }

                Image {
                    visible: root.shownEntry !== null && root.shownEntry.binary
                    anchors.fill: parent
                    anchors.margins: Theme.clipboardPanePadding
                    source: root.previewImage
                    // Same size as the preloader, so this comes from its cache.
                    sourceSize: root.previewDecodeSize
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    smooth: true
                    mipmap: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.shownEntry !== null && root.shownEntry.binary
                        && root.previewImage.length === 0
                    text: "Couldn't load this image"
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.launcherRowFontSize
                }
            }
        }
    }

    onResultsChanged: {
        if (selectedIndex >= results.length)
            selectedIndex = Math.max(0, results.length - 1)
        updateResultCount()
    }

    function opened(): void {
        if (ClipboardService.visible && root.host)
            root.reset()
    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: opened()

    Connections {
        target: ClipboardService

        function onVisibleChanged() {
            root.opened()
        }
    }
}
