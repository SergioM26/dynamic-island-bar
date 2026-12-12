pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import "../Components"
import "../Config"
import "../Controls"
import "../Services"

// Wi-Fi tab: the connected network as the hero with the radio switch, and the
// other networks below. Saved and open networks connect in one click; a new
// secured network asks for its password in place.
// A wrong password reopens the field with a message, and the failed profile
// is forgotten so it does not stay as saved.
// Keyboard: j/k or Up/Down move, Enter connects (or toggles Wi-Fi on the
// first row), Space toggles Wi-Fi, d disconnects, x forgets the focused saved
// network (the connected one on the first row). In the password field, Enter
// connects, Esc cancels, and Ctrl+H shows or hides the password.
FocusScope {
    id: root

    // Whether this tab is the one shown; scanning runs only then.
    property bool active: false
    // 0 is the hero row; networks follow from 1.
    property int focusIndex: 0
    property bool keyboardUsed: false
    // The network asking for a password, if any.
    // Name of the network asking for a password, if any.
    property string passwordName: ""
    // Network name to error message, cleared on the next attempt.
    property var errors: ({})
    // The network last given a new password; forgotten again if it fails.
    property string newProfile: ""
    property bool revealPassword: false
    // Forgetting asks twice: the first request arms it for a few seconds.
    property string forgetArmed: ""

    Timer {
        id: forgetTimer
        interval: 3000
        onTriggered: root.forgetArmed = ""
    }

    readonly property var device: StatusService.wifiDevice
    readonly property var current: StatusService.wifiNetwork
    readonly property bool enabled: Networking.wifiEnabled
    // The list is a snapshot, refreshed every few seconds rather than on every
    // signal change: rebuilding it recreates the rows, which would move them
    // under the pointer and clear a password being typed. It is frozen while
    // a password is asked. Signal icons in the rows still update live.
    // The list holds network names, not networks: networks are deleted when
    // they drop out of a scan, and a list model holding a deleted object
    // crashes Quickshell when it creates a row. Each row looks its network up.
    property var networkKeys: []
    readonly property var networks: networkKeys.map(key => root.networkFor(key))

    function networkFor(name: string): var {
        return root.device?.networks.values.find(network => network?.name === name) ?? null
    }

    function refreshNetworks(): void {
        if (root.passwordName !== "")
            return

        const focusedName = root.focusIndex > 0
            ? root.networkKeys[root.focusIndex - 1] ?? "" : ""
        const next = !root.device || !root.enabled ? [] : root.device.networks.values
            .filter(network => network && !network.connected && network.name.length > 0)
            .sort((a, b) => (b.known - a.known) || (b.signalStrength - a.signalStrength))
            .map(network => network.name)

        const same = next.length === root.networkKeys.length
            && next.every((key, index) => key === root.networkKeys[index])
        if (same)
            return

        root.networkKeys = next
        if (focusedName.length > 0) {
            const index = next.indexOf(focusedName)
            root.focusIndex = index >= 0 ? index + 1 : Math.min(root.focusIndex, next.length)
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.refreshNetworks()
    }

    onEnabledChanged: refreshNetworks()
    onCurrentChanged: refreshNetworks()
    onPasswordNameChanged: refreshNetworks()

    function iconPath(name: string): url {
        return Qt.resolvedUrl("../Assets/Icons/status/" + name + ".svg")
    }

    function signalIcon(strength: real): string {
        return strength >= 0.66 ? "wifi" : strength >= 0.33 ? "wifi-high" : "wifi-low"
    }

    function secured(network: var): bool {
        return network.security !== WifiSecurityType.Open
            && network.security !== WifiSecurityType.Owe
    }

    function setError(name: string, message: string): void {
        const next = Object.assign({}, root.errors)
        if (message.length > 0)
            next[name] = message
        else
            delete next[name]
        root.errors = next
    }

    function activate(network: var): void {
        if (!network)
            return
        root.setError(network.name, "")
        if (network.known || !root.secured(network)) {
            root.passwordName = ""
            network.connect()
        } else {
            root.revealPassword = false
            root.passwordName = network.name
        }
    }

    function connectWithPassword(network: var, password: string): void {
        root.passwordName = ""
        root.forceActiveFocus()
        if (!network || password.length === 0)
            return

        root.setError(network.name, "")
        root.newProfile = network.name
        network.connectWithPsk(password)
    }

    function failed(network: var, reason: int): void {
        const passwordProblem = reason === ConnectionFailReason.NoSecrets
            || reason === ConnectionFailReason.WifiAuthTimeout
            || reason === ConnectionFailReason.WifiClientFailed
            || reason === ConnectionFailReason.WifiClientDisconnected

        if (network.name === root.newProfile && passwordProblem) {
            // Drop the profile saved with the wrong password and ask again.
            root.newProfile = ""
            network.forget()
            root.setError(network.name, "Wrong password")
            root.revealPassword = false
            root.passwordName = network.name
            return
        }

        if (network.name === root.newProfile)
            root.newProfile = ""
        root.setError(network.name, passwordProblem && network.known
            ? "Wrong password" : reason === ConnectionFailReason.WifiNetworkLost
            ? "Out of range" : "Couldn't connect")
    }

    function forget(network: var): void {
        if (!network || !network.known)
            return
        if (root.forgetArmed !== network.name) {
            root.forgetArmed = network.name
            forgetTimer.restart()
            return
        }
        root.forgetArmed = ""
        forgetTimer.stop()
        root.setError(network.name, "")
        network.forget()
    }

    readonly property string connectivityText: {
        if (StatusService.wiredDevice)
            return "Connected · Ethernet in use"
        switch (Networking.connectivity) {
        case NetworkConnectivity.Portal: return "Sign-in required"
        case NetworkConnectivity.Limited:
        case NetworkConnectivity.None: return "Connected · No internet"
        default: return "Connected"
        }
    }

    // Wrong passwords and other failures come from each network.
    Instantiator {
        model: root.device ? root.device.networks : null

        delegate: Connections {
            required property var modelData
            target: modelData

            function onConnectionFailed(reason: int): void {
                root.failed(modelData, reason)
            }

            function onConnectedChanged(): void {
                root.refreshNetworks()
                if (modelData.connected) {
                    root.setError(modelData.name, "")
                    if (root.newProfile === modelData.name)
                        root.newProfile = ""
                }
            }
        }
    }

    function takeFocus(): void {
        root.keyboardUsed = false
        root.passwordName = ""
        root.focusIndex = 0
        list.positionViewAtBeginning()
        root.forceActiveFocus()
    }

    Binding {
        target: root.device
        property: "scannerEnabled"
        value: root.active && root.enabled
        when: root.device !== null
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
            return

        let handled = true
        switch (event.key) {
        case Qt.Key_Up:
        case Qt.Key_K:
        case Qt.Key_Backtab:
            root.focusIndex = Math.max(0, root.focusIndex - 1)
            break
        case Qt.Key_Down:
        case Qt.Key_J:
        case Qt.Key_Tab:
            root.focusIndex = Math.min(root.networkKeys.length, root.focusIndex + 1)
            break
        case Qt.Key_Space:
            Networking.wifiEnabled = !root.enabled
            break
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.focusIndex === 0)
                Networking.wifiEnabled = !root.enabled
            else
                root.activate(root.networks[root.focusIndex - 1])
            break
        case Qt.Key_D:
            root.current?.disconnect()
            break
        case Qt.Key_X:
            root.forget(root.focusIndex === 0 ? root.current
                : root.networks[root.focusIndex - 1])
            break
        default:
            handled = false
        }

        if (handled) {
            root.keyboardUsed = true
            if (root.focusIndex > 0)
                list.positionViewAtIndex(root.focusIndex - 1, ListView.Contain)
            event.accepted = true
        }
    }

    // Hero: the connected network and the radio switch.
    Item {
        id: hero
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding
        height: Theme.connectionHeroHeight

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -Theme.rowFocusInset
            anchors.rightMargin: -Theme.rowFocusInset
            radius: Theme.barButtonRadius
            color: Theme.barButtonHoverColor
            opacity: root.keyboardUsed && root.activeFocus && root.focusIndex === 0 ? 1 : 0
        }

        Rectangle {
            id: heroBadge
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.connectionBadgeSize
            height: width
            radius: width / 2
            color: root.current ? Theme.accentColor : Theme.segmentTrackColor

            ColorizedIcon {
                anchors.centerIn: parent
                width: Theme.barIconSize + 2 * Theme.uiScale
                height: width
                source: root.iconPath(!root.enabled ? "wifi-off"
                    : root.current ? root.signalIcon(root.current.signalStrength) : "wifi")
                color: root.current ? Theme.surfaceColor : Theme.statusIconColor
            }
        }

        Column {
            anchors.left: heroBadge.right
            anchors.leftMargin: 12 * Theme.uiScale
            anchors.right: wifiSwitch.left
            anchors.rightMargin: 12 * Theme.uiScale
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.current ? root.current.name
                    : root.enabled ? "Not connected" : "Wi-Fi is off"
                color: root.current ? Theme.primaryTextColor : Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.connectionHeroFontSize
                font.weight: Font.DemiBold
            }

            Row {
                spacing: 8 * Theme.uiScale
                visible: root.current !== null

                Text {
                    text: root.connectivityText
                    color: root.connectivityText === "Connected"
                        || StatusService.wiredDevice
                        ? Theme.secondaryTextColor : Theme.alertColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                }

                Repeater {
                    model: [
                        { label: "Sign in", show: Networking.connectivity === NetworkConnectivity.Portal,
                          run: () => Quickshell.execDetached(["xdg-open", "http://neverssl.com"]) },
                        { label: "Disconnect", show: true, run: () => root.current?.disconnect() },
                        { label: root.forgetArmed === (root.current?.name ?? "") ? "Forget?" : "Forget",
                          show: true, run: () => root.forget(root.current) }
                    ]

                    Text {
                        id: heroAction
                        required property var modelData
                        visible: modelData.show
                        text: modelData.label
                        color: heroActionArea.containsMouse ? Theme.primaryTextColor : Theme.accentColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.tabCaptionFontSize
                        font.weight: Font.DemiBold

                        MouseArea {
                            id: heroActionArea
                            anchors.fill: parent
                            anchors.margins: -4 * Theme.uiScale
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: heroAction.modelData.run()
                        }
                    }
                }
            }
        }

        ToggleSwitch {
            id: wifiSwitch
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: root.enabled
            onToggled: Networking.wifiEnabled = !root.enabled
        }
    }

    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: hero.bottom
        anchors.topMargin: Theme.connectionListTopMargin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.tabBottomPadding / 2
        anchors.leftMargin: Theme.tabsHorizontalPadding - Theme.rowFocusInset
        anchors.rightMargin: Theme.tabsHorizontalPadding - Theme.rowFocusInset
        clip: true
        spacing: 0
        boundsBehavior: Flickable.StopAtBounds
        model: root.networkKeys

        Text {
            anchors.centerIn: parent
            visible: list.count === 0
            text: !root.enabled ? "Turn on Wi-Fi to see networks"
                : root.device ? "Searching for networks…" : "No Wi-Fi adapter"
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.barTextFontSize
        }

        delegate: Item {
            id: networkRow
            required property string modelData
            required property int index
            readonly property var network: root.networkFor(modelData)
            readonly property bool asking: root.passwordName === modelData
            readonly property bool focused: root.keyboardUsed && root.activeFocus
                && root.focusIndex === index + 1
            readonly property bool connecting: network?.state === ConnectionState.Connecting
            readonly property string error: root.errors[modelData] ?? ""

            width: list.width
            height: Theme.connectionRowHeight + (asking ? Theme.connectionPasswordHeight : 0)

            Behavior on height {
                enabled: !Settings.reduceMotion
                NumberAnimation { duration: Theme.contentTransitionDuration; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.barButtonRadius
                color: Theme.barButtonHoverColor
                opacity: networkRow.focused || networkRow.asking || rowArea.containsMouse ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.pressDuration }
                }
            }

            MouseArea {
                id: rowArea
                width: parent.width
                height: Theme.connectionRowHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.focusIndex = networkRow.index + 1
                    root.activate(networkRow.network)
                }
            }

            ColorizedIcon {
                id: signal
                x: Theme.rowFocusInset
                y: (Theme.connectionRowHeight - height) / 2
                width: Theme.barIconSize
                height: width
                source: root.iconPath(root.signalIcon((networkRow.network?.signalStrength ?? 0)))
                color: Theme.statusIconColor
            }

            Text {
                anchors.left: signal.right
                anchors.leftMargin: 10 * Theme.uiScale
                anchors.right: detail.left
                anchors.rightMargin: 8 * Theme.uiScale
                y: (Theme.connectionRowHeight - height) / 2
                elide: Text.ElideRight
                text: networkRow.modelData
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize + 1 * Theme.uiScale
                font.weight: Font.Medium
            }

            Row {
                id: detail
                anchors.right: parent.right
                anchors.rightMargin: Theme.rowFocusInset
                y: (Theme.connectionRowHeight - height) / 2
                spacing: 6 * Theme.uiScale

                // Forget, on hover over a saved network.
                Text {
                    id: forgetAction
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (networkRow.network?.known ?? false) && !networkRow.connecting
                        && (rowArea.containsMouse || forgetArea.containsMouse
                            || root.forgetArmed === networkRow.modelData)
                    text: root.forgetArmed === networkRow.modelData ? "Forget?" : "Forget"
                    color: forgetArea.containsMouse ? Theme.primaryTextColor : Theme.accentColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                    font.weight: Font.DemiBold

                    MouseArea {
                        id: forgetArea
                        anchors.fill: parent
                        anchors.margins: -4 * Theme.uiScale
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.forget(networkRow.network)
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text.length > 0 && !forgetAction.visible
                    text: networkRow.connecting ? "Connecting…"
                        : networkRow.error.length > 0 ? networkRow.error
                        : (networkRow.network?.known ?? false) ? "Saved" : ""
                    color: networkRow.connecting ? Theme.accentColor
                        : networkRow.error.length > 0 ? Theme.alertColor
                        : Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                    font.weight: networkRow.error.length > 0 ? Font.Medium : Font.Normal
                }

                ColorizedIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (networkRow.network !== null && root.secured(networkRow.network)) && !(networkRow.network?.known ?? false)
                    width: Theme.tabCaptionFontSize + 1 * Theme.uiScale
                    height: width
                    source: root.iconPath("lock")
                    color: Theme.disabledIconColor
                }
            }

            // Password for a new secured network.
            Rectangle {
                id: passwordBox
                visible: networkRow.asking
                x: Theme.rowFocusInset
                y: Theme.connectionRowHeight
                width: parent.width - Theme.rowFocusInset * 2
                height: Theme.connectionPasswordHeight - Theme.rowFocusInset
                radius: Theme.barButtonRadius - 2 * Theme.uiScale
                color: Theme.surfaceColor
                border.width: Theme.focusRingWidth
                border.color: passwordInput.activeFocus ? Theme.accentColor : Theme.segmentSelectionColor

                onVisibleChanged: {
                    if (visible) {
                        passwordInput.text = ""
                        passwordInput.forceActiveFocus()
                    }
                }

                // Show or hide the password.
                MouseArea {
                    id: revealButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.height
                    height: parent.height
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.revealPassword = !root.revealPassword
                        passwordInput.forceActiveFocus()
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: Theme.barIconSize
                        height: width
                        source: root.iconPath(root.revealPassword ? "eye-off" : "eye")
                        color: Theme.statusIconColor
                    }
                }

                TextInput {
                    id: passwordInput
                    anchors.left: parent.left
                    anchors.right: revealButton.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 10 * Theme.uiScale
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
                    color: Theme.primaryTextColor
                    selectionColor: Theme.textSelectionColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.barTextFontSize
                    clip: true

                    Keys.onReturnPressed: event => {
                        root.connectWithPassword(networkRow.network, passwordInput.text)
                        event.accepted = true
                    }
                    Keys.onEnterPressed: event => {
                        root.connectWithPassword(networkRow.network, passwordInput.text)
                        event.accepted = true
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_H && (event.modifiers & Qt.ControlModifier)) {
                            root.revealPassword = !root.revealPassword
                            event.accepted = true
                        }
                    }
                    Keys.onEscapePressed: event => {
                        root.passwordName = ""
                        root.forceActiveFocus()
                        event.accepted = true
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: passwordInput.text.length === 0
                        text: networkRow.error.length > 0
                            ? networkRow.error + ", try again"
                            : "Password for " + networkRow.modelData
                        color: Theme.disabledIconColor
                        font: passwordInput.font
                    }
                }
            }
        }
    }
}
