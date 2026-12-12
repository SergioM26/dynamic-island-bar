import QtQuick

// Takes the mouse wheel and touchpad scrolling over its area, and passes
// clicks and hover through. A MouseArea is used rather than WheelHandler,
// which some views (PathView, nested items) keep from getting the wheel.
//
// Up (or a swipe up / left) counts as +1.
// - Stepped (default): stepped(+1 or -1). A mouse wheel gives one step per
//   notch, at most one per minInterval. A touchpad gives one step per swipe:
//   after a step the rest of the swipe, momentum included, is ignored until
//   it has been still for a moment.
// - continuous: true: scrolled(notches), fractional for touchpads, so a
//   slider follows the fingers smoothly.
MouseArea {
    id: root

    property bool continuous: false
    property int minInterval: 150

    signal stepped(int direction)
    signal scrolled(real notches)

    property real remainder: 0
    property bool swipeUsed: false
    property double lastStep: 0

    acceptedButtons: Qt.NoButton
    z: 10

    Timer {
        id: swipeEnd
        interval: 180
        onTriggered: {
            root.swipeUsed = false
            root.remainder = 0
        }
    }

    function step(direction: int): void {
        const now = Date.now()
        if (now - root.lastStep < root.minInterval)
            return
        root.lastStep = now
        root.stepped(direction)
    }

    onWheel: wheel => {
        wheel.accepted = true
        const vertical = Math.abs(wheel.angleDelta.y) >= Math.abs(wheel.angleDelta.x)
        const delta = vertical ? wheel.angleDelta.y : wheel.angleDelta.x
        if (delta === 0)
            return

        if (root.continuous) {
            root.scrolled(delta / 120)
            return
        }

        const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0
            || Math.abs(delta) % 120 !== 0
        if (!touchpad) {
            root.step(delta > 0 ? 1 : -1)
            return
        }

        swipeEnd.restart()
        if (root.swipeUsed)
            return
        if (root.remainder !== 0 && Math.sign(delta) !== Math.sign(root.remainder))
            root.remainder = 0
        root.remainder += delta
        if (Math.abs(root.remainder) >= 60) {
            root.lastStep = 0
            root.step(root.remainder > 0 ? 1 : -1)
            root.swipeUsed = true
            root.remainder = 0
        }
    }
}
