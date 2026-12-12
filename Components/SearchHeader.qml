import QtQuick
import "../Config"

// Header shared by the launcher, clipboard, and wallpapers: the view's title
// and the mode icons, like the tabbed views' header, and an optional rounded
// search field below with a counter inside.
Item {
    id: root

    // "apps", "clipboard", or "wallpapers".
    required property string mode
    property bool searchable: true
    property string placeholder: ""
    property string counter: ""
    readonly property alias text: field.text
    readonly property alias field: field

    signal escapePressed()
    signal movePressed(int offset)
    signal acceptPressed()
    signal deletePressed()
    // Ctrl+P, or Space while the field is empty (like Quick Look).
    signal previewPressed()

    function clear(): void {
        field.text = ""
    }

    function focusField(): void {
        field.forceActiveFocus()
    }

    implicitHeight: Theme.tabsHeaderHeight
        + (searchable ? Theme.searchFieldHeight + Theme.searchFieldBottomMargin : 0)

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.tabsHorizontalPadding
        y: (Theme.tabsHeaderHeight - height) / 2
        text: modes.title
        color: Theme.primaryTextColor
        font.family: Theme.displayFontFamily
        font.pixelSize: Theme.tabTitleFontSize
        font.weight: Font.DemiBold
    }

    SearchModes {
        id: modes
        current: root.mode
        anchors.right: parent.right
        anchors.rightMargin: Theme.tabsHorizontalPadding - (Theme.tabButtonSize - Theme.tabIconSize) / 2
        y: (Theme.tabsHeaderHeight - height) / 2
    }

    Rectangle {
        id: fieldBox
        visible: root.searchable
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        y: Theme.tabsHeaderHeight
        height: Theme.searchFieldHeight
        radius: Theme.segmentRadius
        color: Theme.segmentTrackColor

        ColorizedIcon {
            id: searchIcon
            anchors.left: parent.left
            anchors.leftMargin: 12 * Theme.uiScale
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.barIconSize
            height: width
            source: Qt.resolvedUrl("../Assets/Icons/status/search.svg")
            color: Theme.statusIconColor
        }

        TextInput {
            id: field
            anchors.left: searchIcon.right
            anchors.leftMargin: 10 * Theme.uiScale
            anchors.right: counterText.left
            anchors.rightMargin: 10 * Theme.uiScale
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.primaryTextColor
            selectionColor: Theme.textSelectionColor
            selectedTextColor: Theme.surfaceColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.searchFieldFontSize
            clip: true

            Keys.priority: Keys.BeforeItem
            Keys.onEscapePressed: event => { root.escapePressed(); event.accepted = true }
            Keys.onDownPressed: event => { root.movePressed(1); event.accepted = true }
            Keys.onUpPressed: event => { root.movePressed(-1); event.accepted = true }
            Keys.onTabPressed: event => { root.movePressed(1); event.accepted = true }
            Keys.onBacktabPressed: event => { root.movePressed(-1); event.accepted = true }
            Keys.onReturnPressed: event => { root.acceptPressed(); event.accepted = true }
            Keys.onEnterPressed: event => { root.acceptPressed(); event.accepted = true }
            Keys.onDeletePressed: event => { root.deletePressed(); event.accepted = true }
            Keys.onPressed: event => {
                if ((event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier))
                        || (event.key === Qt.Key_Space && field.text.length === 0)) {
                    root.previewPressed()
                    event.accepted = true
                }
            }

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: root.placeholder
                color: Theme.disabledIconColor
                font: field.font
                visible: field.text.length === 0
            }
        }

        Text {
            id: counterText
            anchors.right: parent.right
            anchors.rightMargin: 12 * Theme.uiScale
            anchors.verticalCenter: parent.verticalCenter
            text: root.counter
            color: Theme.disabledIconColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.tabCaptionFontSize
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
}
