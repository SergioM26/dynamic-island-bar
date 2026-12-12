pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"
import "../Services"

// The tabbed views: a header with the current tab's title and a numbered tab
// row, above the current tab's content. See docs/DESIGN.md, "Tabbed views".
FocusScope {
    id: root

    required property bool host

    function iconPath(name: string): url {
        return Qt.resolvedUrl("../Assets/Icons/status/" + name + ".svg")
    }

    // Gives keyboard focus to the current tab's content.
    function takeFocus(): void {
        if (!root.host || !TabsService.visible)
            return

        if (TabsService.currentTab === "media")
            mediaView.takeFocus()
        else if (TabsService.currentTab === "battery")
            batteryTab.takeFocus()
        else if (TabsService.currentTab === "sound")
            soundTab.takeFocus()
        else if (TabsService.currentTab === "calendar")
            calendarTab.takeFocus()
        else if (TabsService.currentTab === "wifi")
            wifiTab.takeFocus()
        else if (TabsService.currentTab === "bluetooth")
            bluetoothTab.takeFocus()
        else if (TabsService.currentTab === "timer")
            timerTab.takeFocus()
        else
            keySink.forceActiveFocus()
    }

    // Holds focus for tabs without focusable content yet, so keys still reach
    // the handler below instead of the hidden media controls.
    Item {
        id: keySink
        focus: true
    }

    // Keys the content does not use reach here.
    Keys.onPressed: event => {
        if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + TabsService.tabs.length
                && !(event.modifiers & Qt.ControlModifier)) {
            TabsService.selectIndex(event.key - Qt.Key_1)
            event.accepted = true
        } else if (event.modifiers & Qt.ControlModifier
                && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
            TabsService.selectOffset(event.key === Qt.Key_Backtab
                || (event.modifiers & Qt.ShiftModifier) ? -1 : 1)
            event.accepted = true
        } else if ((event.key === Qt.Key_H || event.key === Qt.Key_L)
                && (event.modifiers & Qt.ShiftModifier)
                && !(event.modifiers & Qt.ControlModifier)) {
            // Vim style: Shift+H and Shift+L move between tabs.
            TabsService.selectOffset(event.key === Qt.Key_H ? -1 : 1)
            event.accepted = true
        } else if (event.key === Qt.Key_Escape
                || (event.key === Qt.Key_Q && !event.modifiers)) {
            TabsService.close()
            event.accepted = true
        }
    }

    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.rightMargin: Theme.tabsHorizontalPadding - (Theme.tabButtonSize - Theme.tabIconSize) / 2
        height: Theme.tabsHeaderHeight

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: TabsService.current.title
            color: Theme.primaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.tabTitleFontSize
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.tabButtonSpacing

            Repeater {
                model: TabsService.tabs

                MouseArea {
                    id: tabButton
                    required property var modelData
                    required property int index
                    readonly property bool current: TabsService.currentTab === modelData.id

                    width: Theme.tabButtonSize
                    height: Theme.tabButtonSize
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        TabsService.select(tabButton.modelData.id)
                        Qt.callLater(root.takeFocus)
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.barButtonRadius
                        color: Theme.barButtonHoverColor
                        opacity: tabButton.current ? 1 : tabButton.containsMouse ? 0.6 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: Theme.contentTransitionDuration }
                        }
                    }

                    ColorizedIcon {
                        anchors.centerIn: parent
                        width: Theme.tabIconSize
                        height: width
                        source: root.iconPath(tabButton.modelData.icon)
                        color: tabButton.current ? Theme.accentColor
                            : tabButton.containsMouse ? Theme.primaryTextColor
                            : Theme.statusIconColor

                        Behavior on color {
                            ColorAnimation { duration: Theme.contentTransitionDuration }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        clip: true

        MediaView {
            id: mediaView
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Theme.mediaTabHeight
            host: root.host
            visible: opacity > 0
            opacity: TabsService.currentTab === "media" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        BatteryTab {
            id: batteryTab
            anchors.fill: parent
            visible: opacity > 0
            opacity: TabsService.currentTab === "battery" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        WifiTab {
            id: wifiTab
            anchors.fill: parent
            active: root.host && TabsService.visible && TabsService.currentTab === "wifi"
            visible: opacity > 0
            opacity: TabsService.currentTab === "wifi" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        BluetoothTab {
            id: bluetoothTab
            anchors.fill: parent
            active: root.host && TabsService.visible && TabsService.currentTab === "bluetooth"
            visible: opacity > 0
            opacity: TabsService.currentTab === "bluetooth" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        CalendarTab {
            id: calendarTab
            anchors.fill: parent
            visible: opacity > 0
            opacity: TabsService.currentTab === "calendar" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        TimerTab {
            id: timerTab
            anchors.fill: parent
            visible: opacity > 0
            opacity: TabsService.currentTab === "timer" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

        SoundTab {
            id: soundTab
            anchors.fill: parent
            visible: opacity > 0
            opacity: TabsService.currentTab === "sound" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.contentTransitionDuration }
            }
        }

    }

    // Views are created on first use, after their open signal; catch up here.
    Component.onCompleted: Qt.callLater(root.takeFocus)

    Connections {
        target: TabsService

        function onVisibleChanged() {
            Qt.callLater(root.takeFocus)
        }

        function onCurrentTabChanged() {
            Qt.callLater(root.takeFocus)
        }
    }
}
