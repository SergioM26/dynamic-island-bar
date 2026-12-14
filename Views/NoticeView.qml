import QtQuick
import Quickshell
import "../Components"
import "../Config"
import "../Services"

// The island showing a notification (app, title, one line of body), or a
// window asking for attention with Go and dismiss. Hovering keeps a
// notification open; a click opens it. See NotificationService.
Item {
    id: root

    // The newest of the shown group: what the notice says.
    readonly property var notification: NotificationService.latest
    readonly property int groupSize: NotificationService.currentGroup.length
    readonly property var attention: NotificationService.currentAttention
    readonly property bool showingNotification: notification !== null

    // The picture for a notification: its own image (a contact's photo),
    // else its icon, else its app's icon.
    function iconFor(item): string {
        if (!item)
            return ""
        if (item.image && item.image.length > 0)
            return item.image
        const icon = item.appIcon ?? ""
        if (icon.startsWith("/") || icon.startsWith("file:") || icon.startsWith("image:"))
            return icon.startsWith("/") ? "file://" + icon : icon
        if (icon.length > 0)
            return Quickshell.iconPath(icon, true)
        const entry = DesktopEntries.heuristicLookup(item.desktopEntry || item.appName)
        return entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
    }

    function plain(text: string): string {
        return (text ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
    }

    HoverHandler {
        id: hover
        onHoveredChanged: NotificationService.hovered = hovered
    }

    Component.onDestruction: NotificationService.hovered = false

    // A notification.
    MouseArea {
        anchors.fill: parent
        visible: root.showingNotification
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                NotificationService.dismiss()
            else
                NotificationService.open()
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: Theme.noticePadding
            width: parent.width - Theme.noticePadding * 2
            spacing: 14 * Theme.uiScale

            Rectangle {
                id: iconTile
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.noticeIconSize
                height: width
                radius: 11 * Theme.uiScale
                color: Theme.segmentSelectionColor
                clip: true

                readonly property string source: root.iconFor(root.notification)

                Image {
                    id: noticeIcon
                    anchors.fill: parent
                    anchors.margins: root.notification?.image ? 0 : 5 * Theme.uiScale
                    source: iconTile.source
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(width * 2, height * 2)
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: noticeIcon.status !== Image.Ready
                    text: NotificationService.appNameOf(root.notification).slice(0, 1).toUpperCase()
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: 18 * Theme.uiScale
                    font.weight: Font.DemiBold
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - iconTile.width - parent.spacing
                    - (more.visible ? more.width + parent.spacing : 0)
                spacing: 2 * Theme.uiScale

                Text {
                    width: parent.width
                    text: NotificationService.appNameOf(root.notification)
                        + (root.groupSize > 1 ? " · " + root.groupSize + " new" : " · now")
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.barTextFontSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.plain(root.notification?.summary ?? "")
                    color: Theme.primaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.noticeTitleFontSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: root.plain(root.notification?.body ?? "")
                    color: Theme.secondaryTextColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabTitleFontSize
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // More waiting behind this one.
            Rectangle {
                id: more
                anchors.verticalCenter: parent.verticalCenter
                visible: NotificationService.queue.length > root.groupSize
                width: moreLabel.implicitWidth + 16 * Theme.uiScale
                height: 22 * Theme.uiScale
                radius: height / 2
                color: Theme.segmentTrackColor

                Text {
                    id: moreLabel
                    anchors.centerIn: parent
                    text: "+" + (NotificationService.queue.length - root.groupSize)
                    color: Theme.focusRingColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.barTextFontSize
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    // A window asking for attention.
    Row {
        visible: !root.showingNotification && root.attention !== null
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.noticePadding - 2 * Theme.uiScale
        width: parent.width - x - 12 * Theme.uiScale
        spacing: 12 * Theme.uiScale

        Rectangle {
            id: attentionTile
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.attentionIconSize
            height: width
            radius: 9 * Theme.uiScale
            color: Theme.segmentSelectionColor

            readonly property string appClass: root.attention?.appClass ?? ""
            readonly property var entry: appClass.length > 0
                ? (DesktopEntries.byId(appClass) ?? DesktopEntries.heuristicLookup(appClass))
                : null

            Image {
                id: attentionIcon
                anchors.fill: parent
                anchors.margins: 4 * Theme.uiScale
                source: attentionTile.entry?.icon ? Quickshell.iconPath(attentionTile.entry.icon, true) : ""
                asynchronous: true
                sourceSize: Qt.size(width * 2, height * 2)
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: attentionIcon.status !== Image.Ready
                text: (root.attention?.appName ?? "?").slice(0, 1).toUpperCase()
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: 15 * Theme.uiScale
                font.weight: Font.DemiBold
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - attentionTile.width - goButton.width - closeButton.width
                - parent.spacing * 3

            Text {
                width: parent.width
                text: root.attention?.appName ?? ""
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.noticeTitleFontSize - 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: "needs attention"
                    + ((root.attention?.workspace ?? -1) > 0
                        ? " · workspace " + root.attention.workspace : "")
                color: Theme.noticeAttentionColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: goButton
            anchors.verticalCenter: parent.verticalCenter
            width: goLabel.implicitWidth + 28 * Theme.uiScale
            height: 32 * Theme.uiScale
            cursorShape: Qt.PointingHandCursor
            onClicked: NotificationService.goToAttention()

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.accentColor
                opacity: goButton.pressed ? 0.8 : 1
            }

            Text {
                id: goLabel
                anchors.centerIn: parent
                text: "Go"
                color: "#111111"
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabTitleFontSize
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: closeButton
            anchors.verticalCenter: parent.verticalCenter
            width: 32 * Theme.uiScale
            height: width
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: NotificationService.dismissAttention()

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: closeButton.containsMouse ? Theme.segmentSelectionColor : Theme.segmentTrackColor
            }

            ColorizedIcon {
                anchors.centerIn: parent
                width: 14 * Theme.uiScale
                height: width
                source: Qt.resolvedUrl("../Assets/Icons/status/x.svg")
                color: Theme.statusIconColor
            }
        }
    }
}
