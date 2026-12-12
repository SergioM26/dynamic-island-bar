pragma ComponentBehavior: Bound

import QtQuick
import "../Components"
import "../Config"
import "../Services"

// Calendar tab: today as the hero on the left, the month grid on the right.
// Dates are in English (TimeService.locale), weeks start on Sunday.
// Keyboard: Left/Right or h/l change month, t or Home returns to today.
// Scrolling over the grid also changes month.
FocusScope {
    id: root

    readonly property var locale: TimeService.locale
    readonly property date today: TimeService.now
    // Months away from the current one.
    property int monthOffset: 0

    readonly property int shownIndex: today.getFullYear() * 12 + today.getMonth() + monthOffset
    readonly property int shownYear: Math.floor(shownIndex / 12)
    readonly property int shownMonth: ((shownIndex % 12) + 12) % 12
    // Locale first day: Qt uses 1 (Monday) to 7 (Sunday); Date uses 0 for Sunday.
    readonly property int firstWeekday: locale.firstDayOfWeek % 7

    // Always six weeks, so the island keeps its size between months.
    readonly property var days: {
        const first = new Date(shownYear, shownMonth, 1)
        const lead = (first.getDay() - firstWeekday + 7) % 7
        const list = []
        for (let index = 0; index < 42; ++index) {
            const day = new Date(shownYear, shownMonth, 1 - lead + index)
            list.push({
                day: day.getDate(),
                inMonth: day.getMonth() === shownMonth,
                // Only within the shown month: neighbor-month days are blank,
                // so today must not mark one of them.
                isToday: day.getMonth() === shownMonth
                    && day.getFullYear() === today.getFullYear()
                    && day.getMonth() === today.getMonth()
                    && day.getDate() === today.getDate()
            })
        }
        return list
    }

    // ISO 8601 week number.
    function isoWeek(date: date): int {
        const day = new Date(date.getFullYear(), date.getMonth(), date.getDate())
        day.setDate(day.getDate() + 3 - (day.getDay() + 6) % 7)
        const firstThursday = new Date(day.getFullYear(), 0, 4)
        return 1 + Math.round(((day - firstThursday) / 86400000
            - 3 + (firstThursday.getDay() + 6) % 7) / 7)
    }

    function takeFocus(): void {
        root.monthOffset = 0
        root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
            return

        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_H:
            root.monthOffset -= 1
            break
        case Qt.Key_Right:
        case Qt.Key_L:
            root.monthOffset += 1
            break
        case Qt.Key_T:
        case Qt.Key_Home:
            root.monthOffset = 0
            break
        default:
            return
        }
        event.accepted = true
    }

    // Today: the weekday in the accent above a large day number.
    Column {
        id: hero
        anchors.left: parent.left
        anchors.leftMargin: Theme.tabsHorizontalPadding
        anchors.top: parent.top
        anchors.topMargin: Theme.calendarHeroTopMargin
        width: Theme.calendarHeroWidth
        spacing: 0

        Text {
            text: root.today.toLocaleDateString(root.locale, "dddd")
            color: Theme.accentColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.tabTitleFontSize
            font.weight: Font.DemiBold
        }

        Text {
            text: root.today.getDate()
            color: Theme.primaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.calendarHeroFontSize
            font.weight: Font.DemiBold
            font.letterSpacing: -1 * Theme.uiScale
            font.features: { "tnum": 1 }
        }

        Text {
            text: "Week " + root.isoWeek(root.today)
            color: Theme.secondaryTextColor
            font.family: Theme.displayFontFamily
            font.pixelSize: Theme.barTextFontSize
            font.weight: Font.Medium
        }
    }

    Item {
        id: month
        anchors.left: hero.right
        anchors.right: parent.right
        anchors.rightMargin: Theme.tabsHorizontalPadding - Theme.calendarNavInset
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        // Month name with previous / next arrows.
        Item {
            id: monthHeader
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.calendarHeaderHeight

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: new Date(root.shownYear, root.shownMonth, 1)
                    .toLocaleDateString(root.locale, root.shownYear === root.today.getFullYear()
                        ? "MMMM" : "MMMM yyyy")
                color: Theme.primaryTextColor
                font.family: Theme.displayFontFamily
                font.pixelSize: Theme.barTextFontSize
                font.weight: Font.DemiBold
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                    model: [
                        { text: "Today", offset: 0 },
                        { icon: "chevron-left", offset: -1 },
                        { icon: "chevron-right", offset: 1 }
                    ]

                    MouseArea {
                        id: navButton
                        required property var modelData
                        // "Today" only shows when another month is shown.
                        visible: modelData.offset !== 0 || root.monthOffset !== 0
                        width: modelData.icon ? Theme.calendarNavSize
                            : navLabel.implicitWidth + 12 * Theme.uiScale
                        height: Theme.calendarNavSize
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.monthOffset = navButton.modelData.offset === 0
                            ? 0 : root.monthOffset + navButton.modelData.offset

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.barButtonRadius
                            color: Theme.barButtonHoverColor
                            opacity: navButton.containsMouse ? 1 : 0
                        }

                        Text {
                            id: navLabel
                            anchors.centerIn: parent
                            visible: !navButton.modelData.icon
                            text: navButton.modelData.text ?? ""
                            color: Theme.accentColor
                            font.family: Theme.displayFontFamily
                            font.pixelSize: Theme.tabCaptionFontSize
                            font.weight: Font.DemiBold
                        }

                        ColorizedIcon {
                            anchors.centerIn: parent
                            visible: !!navButton.modelData.icon
                            width: Theme.calendarNavIconSize
                            height: width
                            source: navButton.modelData.icon
                                ? Qt.resolvedUrl("../Assets/Icons/status/"
                                    + navButton.modelData.icon + ".svg") : ""
                            color: navButton.containsMouse
                                ? Theme.primaryTextColor : Theme.statusIconColor
                        }
                    }
                }
            }
        }

        // Weekday initials.
        Row {
            id: weekdays
            anchors.top: monthHeader.bottom

            Repeater {
                model: 7

                Text {
                    required property int index
                    width: Theme.calendarCellWidth
                    height: Theme.calendarWeekdayHeight
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.locale.dayName((root.firstWeekday + index) % 7,
                        Locale.NarrowFormat)
                    color: Theme.disabledIconColor
                    font.family: Theme.displayFontFamily
                    font.pixelSize: Theme.tabCaptionFontSize
                    font.weight: Font.DemiBold
                }
            }
        }

        Grid {
            anchors.top: weekdays.bottom
            columns: 7

            Repeater {
                model: root.days

                Item {
                    id: cell
                    required property var modelData
                    width: Theme.calendarCellWidth
                    height: Theme.calendarCellHeight

                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.calendarTodaySize
                        height: width
                        radius: width / 2
                        color: Theme.accentColor
                        visible: cell.modelData.isToday
                    }

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.day
                        visible: cell.modelData.inMonth
                        color: cell.modelData.isToday ? Theme.surfaceColor
                            : Theme.primaryTextColor
                        font.family: Theme.displayFontFamily
                        font.pixelSize: Theme.calendarDayFontSize
                        font.weight: cell.modelData.isToday ? Font.Bold : Font.Normal
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }

        // Wheel or touchpad: one month per notch or swipe.
        WheelArea {
            anchors.fill: parent
            onStepped: direction => root.monthOffset -= direction
        }
    }
}
