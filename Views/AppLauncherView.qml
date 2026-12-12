import QtQuick
import Quickshell
import "../Components"
import "../Config"
import "../Services"

FocusScope {
    id: root

    required property bool host
    property int selectedIndex: 0
    property string query: searchHeader.text.trim().toLowerCase()
    readonly property var applications: DesktopEntries.applications.values
    readonly property var results: {
        const needle = root.query
        const matches = root.applications.filter(entry => {
            if (needle.length === 0)
                return true

            const searchable = [
                entry.name ?? "",
                entry.genericName ?? "",
                entry.comment ?? "",
                (entry.keywords ?? []).join(" ")
            ].join(" ").toLowerCase()

            return searchable.includes(needle)
        })

        matches.sort((left, right) => {
            const leftName = left.name.toLowerCase()
            const rightName = right.name.toLowerCase()
            const leftStarts = needle.length > 0 && leftName.startsWith(needle)
            const rightStarts = needle.length > 0 && rightName.startsWith(needle)

            if (leftStarts !== rightStarts)
                return leftStarts ? -1 : 1

            return leftName.localeCompare(rightName)
        })

        return matches
    }

    function selectOffset(offset: int): void {
        if (results.length === 0)
            return

        selectedIndex = (selectedIndex + offset + results.length) % results.length
        resultsList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function launchSelected(): void {
        if (results.length === 0)
            return

        const entry = results[selectedIndex]
        AppLauncherService.launch(entry)
    }

    function reset(): void {
        searchHeader.clear()
        selectedIndex = 0
        updateResultCount()
        resultsList.positionViewAtBeginning()
        Qt.callLater(searchHeader.focusField)
    }

    function updateResultCount(): void {
        if (host && AppLauncherService.visible)
            AppLauncherService.resultCount = results.length
    }

    SearchHeader {
        id: searchHeader
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        mode: "apps"
        placeholder: "Search apps"
        counter: root.query.length > 0 ? root.results.length + " of " + root.applications.length : ""
        onEscapePressed: AppLauncherService.close()
        onMovePressed: offset => root.selectOffset(offset)
        onAcceptPressed: root.launchSelected()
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

            width: resultsList.width - (scrollbar.visible ? Theme.launcherScrollbarSpacing : 0)
            height: Theme.launcherRowHeight
            radius: Theme.barButtonRadius
            color: rowTap.pressed
                ? Theme.segmentSelectionColor
                : root.selectedIndex === index
                    ? Theme.barButtonHoverColor
                    : "transparent"

            Image {
                id: appIcon
                anchors.left: parent.left
                anchors.leftMargin: Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.launcherAppIconSize
                height: Theme.launcherAppIconSize
                source: modelData.icon.length > 0
                    ? Quickshell.iconPath(modelData.icon, true)
                    : ""
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            Rectangle {
                anchors.fill: appIcon
                radius: Theme.launcherIconRadius
                color: Theme.badgeColor
                visible: appIcon.status !== Image.Ready

                Text {
                    anchors.centerIn: parent
                    text: row.modelData.name.length > 0
                        ? row.modelData.name.charAt(0).toUpperCase()
                        : "?"
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.launcherFallbackIconFontSize
                }
            }

            Text {
                anchors.left: appIcon.right
                anchors.leftMargin: Theme.launcherRowContentSpacing
                anchors.right: description.left
                anchors.rightMargin: Theme.launcherRowContentSpacing
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.weight: Font.Medium
                font.pixelSize: Theme.launcherRowFontSize
                elide: Text.ElideRight
            }

            Text {
                id: description
                anchors.right: parent.right
                anchors.rightMargin: Theme.rowFocusInset + 4 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.launcherDescriptionWidth
                text: row.modelData.genericName || row.modelData.comment
                color: Theme.disabledIconColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.launcherDescriptionFontSize
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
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
                    root.selectedIndex = row.index
                    root.launchSelected()
                }
            }

            Behavior on color {
                ColorAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        Text {
            anchors.centerIn: parent
            text: "No applications found"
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

    onResultsChanged: {
        if (selectedIndex >= results.length)
            selectedIndex = Math.max(0, results.length - 1)
        updateResultCount()
    }

    function opened(): void {
        if (AppLauncherService.visible && root.host)
            root.reset()
    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: opened()

    Connections {
        target: AppLauncherService

        function onVisibleChanged() {
            root.opened()
        }
    }
}
