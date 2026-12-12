pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"
import "../Services"

// Timer tab: a large ring with the time inside, presets and the controls
// beside it.
//
// Setting the time (no timer running):
// - Wheel over the minutes or the seconds changes them.
// - Enter, or a click on the time, starts typing it like a microwave:
//   1 2 0 0 gives 12:00. Enter starts, Esc stops typing.
// - j/k take off or add a minute.
// - A preset sets that time and starts it.
// Running: Space pauses and resumes, j/k take off or add a minute, x cancels.
// Number keys switch tabs except while typing the time.
FocusScope {
    id: root

    property bool editing: false
    // Digits typed while editing, at most four (mmss).
    property string typed: ""

    readonly property bool active: TimerService.active
    // Seconds shown in the ring: the time left, the typed time, or the draft.
    readonly property real shownSeconds: active ? TimerService.remaining
        : editing ? typedSeconds : TimerService.draft
    readonly property int wholeSeconds: Math.ceil(shownSeconds)
    readonly property color timeColor: editing ? Theme.accentColor
        : TimerService.paused ? Theme.secondaryTextColor : Theme.primaryTextColor
    readonly property int typedSeconds: {
        const digits = ("0000" + typed).slice(-4)
        return parseInt(digits.slice(0, 2)) * 60 + parseInt(digits.slice(2))
    }

    function takeFocus(): void {
        root.editing = false
        root.forceActiveFocus()
    }

    function startEditing(): void {
        if (root.active)
            return
        root.typed = ""
        root.editing = true
    }

    function finishEditing(start: bool): void {
        if (root.typed.length > 0)
            TimerService.setDraft(root.typedSeconds)
        root.editing = false
        root.typed = ""
        if (start)
            root.startOrToggle()
    }

    function startOrToggle(): void {
        if (root.active)
            TimerService.togglePause()
        else
            TimerService.start(TimerService.draft)
    }

    function adjustMinutes(minutes: int): void {
        if (root.active) {
            if (minutes > 0)
                TimerService.addMinute()
            else
                TimerService.removeMinute()
        } else {
            TimerService.setDraft(TimerService.draft + minutes * 60)
        }
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier))
            return

        if (root.editing) {
            if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
                if (root.typed.length < 4)
                    root.typed = (root.typed + (event.key - Qt.Key_0)).replace(/^0+/, "")
                event.accepted = true
            } else if (event.key === Qt.Key_Backspace) {
                root.typed = root.typed.slice(0, -1)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.finishEditing(true)
                event.accepted = true
            } else if (event.key === Qt.Key_Escape) {
                root.editing = false
                root.typed = ""
                event.accepted = true
            }
            return
        }

        if (event.modifiers & Qt.ShiftModifier)
            return

        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.active)
                TimerService.togglePause()
            else
                root.startEditing()
            break
        case Qt.Key_Space:
            root.startOrToggle()
            break
        case Qt.Key_K:
        case Qt.Key_Up:
            root.adjustMinutes(1)
            break
        case Qt.Key_J:
        case Qt.Key_Down:
            root.adjustMinutes(-1)
            break
        case Qt.Key_X:
            TimerService.cancel()
            break
        default:
            return
        }
        event.accepted = true
    }

    // The ring with the time inside.
    Item {
        id: dial
        anchors.left: parent.left
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.top: parent.top
        anchors.topMargin: 2 * Theme.uiScale
        width: Theme.timerRingSize
        height: width

        TimerRing {
            anchors.fill: parent
            lineWidth: Theme.timerRingWidth
            progress: root.active ? TimerService.progress : 1
            color: TimerService.paused ? Theme.statusIconColor
                : root.active ? Theme.accentColor
                : Qt.alpha(Theme.accentColor, root.editing ? 0.55 : 0.3)
        }

        Column {
            anchors.centerIn: parent
            spacing: 2 * Theme.uiScale

            // Minutes and seconds, each with its own wheel while setting.
            Row {
                anchors.horizontalCenter: parent.horizontalCenter

                TimePart {
                    text: Math.floor(root.wholeSeconds / 60).toString().padStart(2, "0")
                    baseColor: root.timeColor
                    settable: !root.active && !root.editing
                    onAdjusted: direction => TimerService.setDraft(TimerService.draft + direction * 60)
                }
                Text {
                    text: ":"
                    color: root.timeColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.timerTimeFontSize
                    font.weight: Font.DemiBold
                }
                TimePart {
                    text: (root.wholeSeconds % 60).toString().padStart(2, "0")
                    baseColor: root.timeColor
                    settable: !root.active && !root.editing
                    onAdjusted: direction => TimerService.setDraft(TimerService.draft + direction * 5)
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.editing ? "Type the time"
                    : TimerService.paused ? "Paused"
                    : root.active ? TimerService.describe(TimerService.duration).replace(/ timer$/, "")
                    : "Click to type"
                color: root.editing ? Theme.accentColor : Theme.secondaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.tabCaptionFontSize
                font.weight: Font.Medium
            }
        }

        // A click on the time starts typing it.
        TapHandler {
            enabled: !root.active
            onTapped: {
                root.forceActiveFocus()
                if (root.editing)
                    root.finishEditing(false)
                else
                    root.startEditing()
            }
        }
    }

    // Presets above, controls below.
    Item {
        anchors.left: dial.right
        anchors.leftMargin: 16 * Theme.uiScale
        anchors.right: parent.right
        anchors.rightMargin: Theme.tabsHorizontalPadding
        anchors.top: dial.top
        anchors.bottom: dial.bottom

        Grid {
            id: presetGrid
            anchors.top: parent.top
            anchors.topMargin: 8 * Theme.uiScale
            width: parent.width
            columns: 3
            spacing: Theme.timerChipSpacing

            Repeater {
                model: TimerService.presets

                MouseArea {
                    id: preset
                    required property int modelData
                    readonly property bool current: !root.active
                        && TimerService.draft === preset.modelData * 60

                    width: (presetGrid.width - Theme.timerChipSpacing * 2) / 3
                    height: Theme.timerChipHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.editing = false
                        TimerService.start(preset.modelData * 60)
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: preset.pressed ? Theme.segmentSelectionColor
                            : preset.containsMouse ? Theme.barButtonHoverColor
                            : Theme.segmentTrackColor
                        border.width: preset.current ? Math.max(1, Theme.uiScale) : 0
                        border.color: Qt.alpha(Theme.accentColor, 0.6)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: preset.modelData + " min"
                        color: preset.containsMouse || preset.current
                            ? Theme.accentColor : Theme.primaryTextColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.tabCaptionFontSize
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }

        Row {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6 * Theme.uiScale
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14 * Theme.uiScale

            // Start, pause, or resume.
            RoundButton {
                icon: TimerService.running ? "../media/pause-fill" : "../media/play"
                primary: true
                onActivated: {
                    if (root.editing)
                        root.finishEditing(true)
                    else
                        root.startOrToggle()
                }
            }

            // Cancel the timer, or stop typing.
            RoundButton {
                icon: "x"
                enabled: root.active || root.editing
                onActivated: {
                    if (root.editing) {
                        root.editing = false
                        root.typed = ""
                    } else {
                        TimerService.cancel()
                    }
                }
            }
        }
    }
}
