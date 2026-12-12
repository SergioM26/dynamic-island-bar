import QtQuick
import "../Components"
import "../Controls"
import "../Services"
import "../Config"

// Password prompt for polkit, styled like the tabbed views: a header with a
// lock badge and the title, the app's message, a rounded field with a
// reveal button, and the actions on the right. The island sizes to it.
FocusScope {
    id: root

    readonly property var flow: PolkitService.flow
    property string fallbackError: ""
    property bool revealed: false
    readonly property string errorText: root.flow?.supplementaryIsError
        ? (root.flow?.supplementaryMessage ?? "") : root.fallbackError
    readonly property string infoText: root.flow?.supplementaryIsError
        ? "" : (root.flow?.supplementaryMessage ?? "")

    function focusInput(): void {
        if (flow?.isResponseRequired)
            responseInput.forceActiveFocus()
    }

    function clearInput(): void {
        responseInput.clear()
    }

    function submit(): void {
        if (!flow?.isResponseRequired || responseInput.text.length === 0)
            return

        root.fallbackError = ""
        const response = responseInput.text
        responseInput.clear()
        PolkitService.submit(response)
    }

    function cancel(): void {
        responseInput.clear()
        PolkitService.cancel()
    }

    Keys.onEscapePressed: event => {
        root.cancel()
        event.accepted = true
    }

    Binding {
        target: PolkitService
        property: "contentHeight"
        value: Math.ceil(content.implicitHeight + Theme.tabsHorizontalPadding * 2)
    }

    Column {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.tabsHorizontalPadding
        spacing: Theme.authenticationElementSpacing

        // Lock badge and title
        Row {
            spacing: 10 * Theme.uiScale

            Rectangle {
                width: Theme.authenticationBadgeSize
                height: width
                radius: width / 2
                color: Qt.alpha(Theme.accentColor, 0.16)

                ColorizedIcon {
                    anchors.centerIn: parent
                    width: Theme.barIconSize
                    height: width
                    source: Qt.resolvedUrl("../Assets/Icons/status/lock.svg")
                    color: Theme.accentColor
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Authentication required"
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabTitleFontSize
                font.weight: Font.DemiBold
            }
        }

        Text {
            width: parent.width
            text: root.flow?.message ?? "An application requires authorization."
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.launcherRowFontSize
            lineHeight: 1.15
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }

        // Password field; red and shaking after a wrong password.
        Rectangle {
            id: field
            width: parent.width
            height: Theme.authenticationInputHeight
            radius: Theme.segmentRadius
            color: Theme.segmentTrackColor
            border.width: root.errorText.length > 0 || responseInput.activeFocus
                ? Math.max(1, Theme.uiScale) : 0
            border.color: root.errorText.length > 0 ? Theme.alertColor : Theme.segmentSelectionColor
            visible: root.flow?.isResponseRequired ?? false

            transform: Translate { id: shakeOffset }

            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeOffset; property: "x"; to: -8 * Theme.uiScale; duration: 45 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 7 * Theme.uiScale; duration: 70 }
                NumberAnimation { target: shakeOffset; property: "x"; to: -4 * Theme.uiScale; duration: 60 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 2 * Theme.uiScale; duration: 50 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 40 }
            }

            ColorizedIcon {
                id: lockIcon
                anchors.left: parent.left
                anchors.leftMargin: 12 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.barIconSize
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/lock.svg")
                color: Theme.statusIconColor
            }

            Text {
                anchors.left: responseInput.left
                anchors.verticalCenter: parent.verticalCenter
                text: (root.flow?.inputPrompt ?? "Password").replace(/:\s*$/, "")
                color: Theme.disabledIconColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.searchFieldFontSize
                visible: responseInput.text.length === 0
            }

            TextInput {
                id: responseInput
                anchors.left: lockIcon.right
                anchors.leftMargin: 10 * Theme.uiScale
                anchors.right: revealButton.left
                anchors.rightMargin: 6 * Theme.uiScale
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                color: Theme.primaryTextColor
                selectionColor: Theme.textSelectionColor
                selectedTextColor: Theme.surfaceColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.searchFieldFontSize
                font.letterSpacing: echoMode === TextInput.Password
                    ? Theme.authenticationPasswordSpacing : 0
                verticalAlignment: TextInput.AlignVCenter
                echoMode: root.revealed || root.flow?.responseVisible
                    ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                enabled: root.flow?.isResponseRequired ?? false
                clip: true

                onTextChanged: {
                    if (text.length > 0)
                        root.fallbackError = ""
                }

                Keys.onReturnPressed: event => {
                    root.submit()
                    event.accepted = true
                }
                Keys.onEnterPressed: event => {
                    root.submit()
                    event.accepted = true
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_H && (event.modifiers & Qt.ControlModifier)) {
                        root.revealed = !root.revealed
                        event.accepted = true
                    }
                }
            }

            // Show or hide the password (Ctrl+H).
            MouseArea {
                id: revealButton
                anchors.right: parent.right
                anchors.rightMargin: 5 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.tabButtonSize - 2 * Theme.uiScale
                height: width
                visible: !(root.flow?.responseVisible ?? false)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.revealed = !root.revealed
                    responseInput.forceActiveFocus()
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.barButtonRadius
                    color: Theme.barButtonHoverColor
                    opacity: revealButton.containsMouse ? 1 : 0
                }

                ColorizedIcon {
                    anchors.centerIn: parent
                    width: Theme.barIconSize
                    height: width
                    source: Qt.resolvedUrl("../Assets/Icons/status/"
                        + (root.revealed ? "eye-off" : "eye") + ".svg")
                    color: revealButton.containsMouse ? Theme.primaryTextColor : Theme.statusIconColor
                }
            }
        }

        // Wrong password, or a note from polkit.
        Text {
            width: parent.width
            visible: text.length > 0
            text: root.errorText.length > 0 ? root.errorText : root.infoText
            color: root.errorText.length > 0 ? Theme.alertColor : Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.tabCaptionFontSize
            font.weight: Font.Medium
            wrapMode: Text.Wrap
        }

        Item {
            width: parent.width
            height: Theme.authenticationButtonHeight

            Row {
                anchors.right: parent.right
                spacing: 8 * Theme.uiScale

                ActionButton {
                    height: Theme.authenticationButtonHeight
                    label: "Cancel"
                    onClicked: root.cancel()
                }

                ActionButton {
                    height: Theme.authenticationButtonHeight
                    label: "Authenticate"
                    primary: true
                    enabled: (root.flow?.isResponseRequired ?? false) && responseInput.text.length > 0
                    onClicked: root.submit()
                }
            }
        }
    }

    function opened(): void {
        root.fallbackError = ""
        root.revealed = false
        root.clearInput()
        Qt.callLater(root.focusInput)
    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: {
        if (PolkitService.active)
            opened()
    }

    Connections {
        target: PolkitService

        function onAuthenticationStarted() {
            root.opened()
        }

        function onAuthenticationEnded() {
            root.fallbackError = ""
            root.revealed = false
            root.clearInput()
        }
    }

    Connections {
        target: root.flow

        function onIsResponseRequiredChanged() {
            root.clearInput()
            Qt.callLater(root.focusInput)
        }

        function onAuthenticationFailed() {
            root.fallbackError = "Wrong password. Try again."
            root.clearInput()
            shake.restart()
            Qt.callLater(root.focusInput)
        }
    }
}
