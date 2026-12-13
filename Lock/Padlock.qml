import QtQuick
import QtQuick.Shapes
import "../Config"

// A padlock drawn with strokes, in 24-unit icon space like the Lucide icons.
// open lifts the shackle off the body.
Item {
    id: root

    property color color: Theme.primaryTextColor
    property bool open: false
    readonly property real unit: width / 24
    readonly property real stroke: 2.4 * unit

    implicitWidth: Theme.lockPadlockSize
    implicitHeight: implicitWidth

    Behavior on color {
        ColorAnimation { duration: Theme.colorTransitionDuration }
    }

    // Shackle: a U over the body. Opening lifts it by a quarter of the icon.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        transform: Translate {
            y: root.open ? -4.5 * root.unit : 0

            Behavior on y {
                NumberAnimation {
                    duration: Theme.lockFadeDuration
                    easing.type: Easing.OutBack
                }
            }
        }

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            startX: 8 * root.unit
            startY: 11 * root.unit
            PathLine { x: 8 * root.unit; y: 7 * root.unit }
            PathArc {
                x: 16 * root.unit
                y: 7 * root.unit
                radiusX: 4 * root.unit
                radiusY: 4 * root.unit
            }
            PathLine { x: 16 * root.unit; y: 11 * root.unit }
        }
    }

    // Body.
    Rectangle {
        x: 4 * root.unit
        y: 11 * root.unit
        width: 16 * root.unit
        height: 10 * root.unit
        radius: 2.5 * root.unit
        color: "transparent"
        border.width: root.stroke
        border.color: root.color
    }
}
