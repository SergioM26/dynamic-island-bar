import QtQuick
import QtQuick.Shapes

// A square filled at one corner and cut by a quarter circle centered on the
// opposite corner. Used for the island's ears and the rounded screen corners.
Shape {
    id: corner

    // "topLeft", "topRight", "bottomLeft" or "bottomRight": the filled corner.
    property string filledCorner: "topLeft"
    property real radius: 14
    property color color: "black"

    readonly property bool fillLeft: filledCorner.endsWith("Left")
    readonly property bool fillTop: filledCorner.startsWith("top")
    readonly property real cornerX: fillLeft ? 0 : radius
    readonly property real cornerY: fillTop ? 0 : radius
    readonly property real centerX: fillLeft ? radius : 0
    readonly property real centerY: fillTop ? radius : 0

    width: radius
    height: radius
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: corner.color
        startX: corner.cornerX
        startY: corner.cornerY

        PathLine { x: corner.centerX; y: corner.cornerY }
        PathArc {
            x: corner.cornerX
            y: corner.centerY
            radiusX: corner.radius
            radiusY: corner.radius
            direction: corner.filledCorner === "topRight"
                || corner.filledCorner === "bottomLeft"
                ? PathArc.Clockwise : PathArc.Counterclockwise
        }
        PathLine { x: corner.cornerX; y: corner.cornerY }
    }
}
