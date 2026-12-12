pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import "../Components"
import "../Config"
import "../Controls"
import "../Services"

// Bluetooth tab: the connected device as the hero with the radio switch, the
// paired devices below, then new devices found nearby. Paired devices connect
// or disconnect in one click; a new device pairs, is trusted, and connects.
// Discovery runs only while the tab is shown. Like the Wi-Fi tab, the list is
// a snapshot refreshed every few seconds so rows do not move under the pointer.
// Keyboard: j/k or Up/Down move, Enter connects or disconnects (toggles
// Bluetooth on the first row), Space toggles Bluetooth, x forgets the focused
// paired device (asks twice).
FocusScope {
    id: root

    property bool active: false
    // 0 is the hero row; devices follow from 1.
    property int focusIndex: 0
    property bool keyboardUsed: false
    property string forgetArmed: ""

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property var current: StatusService.bluetoothDevice

    // The list holds device addresses, not devices: BlueZ deletes unpaired
    // devices when discovery stops, and a list model holding a deleted object
    // crashes Quickshell when it creates a row. Each row looks its device up.
    property var deviceKeys: []
    readonly property var devices: deviceKeys.map(key => root.deviceFor(key))

    function deviceFor(address: string): var {
        return root.adapter?.devices.values.find(device => device?.address === address) ?? null
    }

    function iconPath(name: string): url {
        return Qt.resolvedUrl("../Assets/Icons/status/" + name + ".svg")
    }

    // BlueZ icon names (freedesktop) to the bundled icons.
    function deviceIcon(device: var): string {
        const icon = device?.icon ?? ""
        if (icon.includes("headset") || icon.includes("headphone"))
            return "headphones"
        if (icon.includes("mouse"))
            return "mouse"
        if (icon.includes("keyboard"))
            return "keyboard"
        if (icon.includes("phone"))
            return "smartphone"
        if (icon.includes("gaming") || icon.includes("joystick"))
            return "gamepad"
        if (icon.includes("speaker") || icon.includes("audio"))
            return "speaker"
        return "bluetooth"
    }

    function deviceName(device: var): string {
        return device?.name || device?.deviceName || device?.address || ""
    }

    // Devices sharing a name (a mouse paired on two channels) are told apart
    // by the end of their address.
    function rowLabel(device: var): string {
        const name = root.deviceName(device)
        const twins = root.devices.filter(other => other && root.deviceName(other) === name).length
            + (root.current && root.deviceName(root.current) === name ? 1 : 0)
        return twins > 1 ? name + "  ·  " + (device.address ?? "").slice(-5) : name
    }

    function busy(device: var): bool {
        if (!device)
            return false
        return device.pairing
            || device.state === BluetoothDeviceState.Connecting
            || device.state === BluetoothDeviceState.Disconnecting
    }

    function activate(device: var): void {
        if (!device || root.busy(device))
            return

        if (device.connected) {
            device.disconnect()
        } else if (device.paired) {
            device.connect()
        } else {
            device.trusted = true
            root.pendingPair = device.address
            device.pair()
        }
    }

    // A device paired from here connects as soon as pairing ends.
    property string pendingPair: ""

    // Rebuild the snapshot when a device disappears (forgotten or removed),
    // so no row points at a destroyed device.
    Instantiator {
        model: root.adapter ? root.adapter.devices : null
        onObjectRemoved: Qt.callLater(root.refreshDevices)

        delegate: Connections {
            required property var modelData
            target: modelData

            function onPairedChanged(): void {
                if (modelData.paired && modelData.address === root.pendingPair) {
                    root.pendingPair = ""
                    modelData.connect()
                }
                root.refreshDevices()
            }
        }
    }

    function forget(device: var): void {
        if (!device || !device.paired)
            return
        if (root.forgetArmed !== device.address) {
            root.forgetArmed = device.address
            forgetTimer.restart()
            return
        }
        root.forgetArmed = ""
        forgetTimer.stop()
        device.forget()
    }

    function refreshDevices(): void {
        const focused = root.focusIndex > 0 ? root.deviceKeys[root.focusIndex - 1] : null
        const all = !root.adapter || !root.enabled ? [] : root.adapter.devices.values
        const named = all.filter(device => device && device !== root.current
            && (device.paired || (device.name ?? "").length > 0))
        const byName = (a, b) => root.deviceName(a).localeCompare(root.deviceName(b))
        const paired = named.filter(device => device.paired)
            .sort((a, b) => (b.connected - a.connected) || byName(a, b))
        const found = named.filter(device => !device.paired).sort(byName)
        const next = paired.concat(found).map(device => device.address)

        const same = next.length === root.deviceKeys.length
            && next.every((key, index) => key === root.deviceKeys[index])
        if (same)
            return

        root.deviceKeys = next
        if (focused) {
            const index = next.indexOf(focused)
            root.focusIndex = index >= 0 ? index + 1 : Math.min(root.focusIndex, next.length)
        }
    }

    function takeFocus(): void {
        root.keyboardUsed = false
        root.focusIndex = 0
        root.refreshDevices()
        list.positionViewAtBeginning()
        root.forceActiveFocus()
    }

    Timer {
        id: forgetTimer
        interval: 3000
        onTriggered: root.forgetArmed = ""
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.refreshDevices()
    }

    onEnabledChanged: refreshDevices()
    onCurrentChanged: refreshDevices()

    // Look for new devices while the tab is shown.
    Binding {
        target: root.adapter
        property: "discovering"
        value: root.active && root.enabled
        when: root.adapter !== null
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
            root.focusIndex = Math.min(root.deviceKeys.length, root.focusIndex + 1)
            break
        case Qt.Key_Space:
            if (root.adapter)
                root.adapter.enabled = !root.enabled
            break
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.focusIndex === 0) {
                if (root.adapter)
                    root.adapter.enabled = !root.enabled
            } else {
                root.activate(root.devices[root.focusIndex - 1])
            }
            break
        case Qt.Key_D:
            root.current?.disconnect()
            break
        case Qt.Key_X:
            root.forget(root.focusIndex === 0 ? root.current
                : root.devices[root.focusIndex - 1])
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

    // Hero: the connected device and the radio switch.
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
                source: root.iconPath(root.current ? root.deviceIcon(root.current) : "bluetooth")
                color: root.current ? Theme.surfaceColor
                    : root.enabled ? Theme.statusIconColor : Theme.disabledIconColor
            }
        }

        Column {
            anchors.left: heroBadge.right
            anchors.leftMargin: 12 * Theme.uiScale
            anchors.right: btSwitch.left
            anchors.rightMargin: 12 * Theme.uiScale
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.current ? root.deviceName(root.current)
                    : !root.adapter ? "No Bluetooth adapter"
                    : root.enabled ? "Not connected" : "Bluetooth is off"
                color: root.current ? Theme.primaryTextColor : Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.connectionHeroFontSize
                font.weight: Font.DemiBold
            }

            Row {
                spacing: 8 * Theme.uiScale
                visible: root.current !== null

                Text {
                    text: root.current?.batteryAvailable
                        ? "Connected · " + Math.round(root.current.battery * 100) + "%"
                        : "Connected"
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                    font.features: { "tnum": 1 }
                }

                Repeater {
                    model: [
                        { label: "Disconnect", run: () => root.current?.disconnect() },
                        { label: root.forgetArmed === (root.current?.address ?? "")
                            ? "Forget?" : "Forget", run: () => root.forget(root.current) }
                    ]

                    Text {
                        id: heroAction
                        required property var modelData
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
            id: btSwitch
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.adapter !== null
            checked: root.enabled
            onToggled: root.adapter.enabled = !root.enabled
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
        boundsBehavior: Flickable.StopAtBounds
        model: root.deviceKeys

        Text {
            anchors.centerIn: parent
            visible: list.count === 0
            text: !root.adapter ? "No Bluetooth adapter"
                : !root.enabled ? "Turn on Bluetooth to see devices"
                : "Searching for devices…"
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.barTextFontSize
        }

        delegate: Item {
            id: deviceRow
            required property string modelData
            required property int index
            readonly property var device: root.deviceFor(modelData)
            readonly property bool focused: root.keyboardUsed && root.activeFocus
                && root.focusIndex === index + 1
            readonly property bool armed: root.forgetArmed === modelData
            // The first unpaired device carries the "New devices" heading.
            readonly property bool firstNew: device !== null && !device.paired
                && (index === 0 || (root.devices[index - 1]?.paired ?? false))
            readonly property real headingSpace: firstNew ? Theme.connectionSectionHeight : 0

            width: list.width
            height: Theme.connectionRowHeight + headingSpace

            Text {
                visible: deviceRow.firstNew
                x: Theme.rowFocusInset
                y: deviceRow.headingSpace - height - 4 * Theme.uiScale
                text: "New devices"
                color: Theme.disabledIconColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabCaptionFontSize
                font.weight: Font.DemiBold
            }

            Item {
                id: rowBody
                y: deviceRow.headingSpace
                width: parent.width
                height: Theme.connectionRowHeight

            Rectangle {
                anchors.fill: parent
                radius: Theme.barButtonRadius
                color: Theme.barButtonHoverColor
                opacity: deviceRow.focused || rowArea.containsMouse ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.pressDuration }
                }
            }

            MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.focusIndex = deviceRow.index + 1
                    root.activate(deviceRow.device)
                }
            }

            ColorizedIcon {
                id: kind
                x: Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.barIconSize
                height: width
                source: root.iconPath(root.deviceIcon(deviceRow.device))
                color: (deviceRow.device?.connected ?? false) ? Theme.accentColor : Theme.statusIconColor
            }

            Text {
                anchors.left: kind.right
                anchors.leftMargin: 10 * Theme.uiScale
                anchors.right: detail.left
                anchors.rightMargin: 8 * Theme.uiScale
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: root.rowLabel(deviceRow.device)
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize + 1 * Theme.uiScale
                font.weight: Font.Medium
            }

            Row {
                id: detail
                anchors.right: parent.right
                anchors.rightMargin: Theme.rowFocusInset
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6 * Theme.uiScale

                // Forget, on hover over a paired device.
                Text {
                    id: forgetAction
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (deviceRow.device?.paired ?? false) && !root.busy(deviceRow.device)
                        && (rowArea.containsMouse || forgetArea.containsMouse || deviceRow.armed)
                    text: deviceRow.armed ? "Forget?" : "Forget"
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
                        onClicked: root.forget(deviceRow.device)
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text.length > 0 && !forgetAction.visible
                    readonly property var device: deviceRow.device
                    text: !device ? ""
                        : device.pairing ? "Pairing…"
                        : device.state === BluetoothDeviceState.Connecting ? "Connecting…"
                        : device.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                        : device.connected
                            ? (device.batteryAvailable
                                ? Math.round(device.battery * 100) + "%" : "Connected")
                        : device.paired ? "" : "Pair"
                    color: root.busy(device) || !(device?.paired ?? true)
                        ? Theme.accentColor : Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                    font.weight: !(device?.paired ?? true) ? Font.DemiBold : Font.Normal
                    font.features: { "tnum": 1 }
                }
            }
            }
        }
    }
}
