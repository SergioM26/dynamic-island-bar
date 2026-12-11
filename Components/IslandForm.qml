import QtQuick
import QtQuick.Effects
import "../Config"

Item {
    id: islandForm

    property color borderColor: Theme.batteryNormalColor
    property real borderWidth: Theme.borderWidth
    property real cornerRadius: height / 2
    // Attached: square top corners joined to the screen edge by concave ears.
    property bool attached: false
    property real earRadius: Theme.islandEarRadius
    property real shadowBlur: Theme.compactShadowBlur
    property real shadowOpacity: Theme.compactShadowOpacity
    property real shadowVerticalOffset: Theme.compactShadowVerticalOffset

    readonly property real earSize: attached ? earRadius : 0

    // The body and its ears form one silhouette so the shadow follows both.
    Item {
        id: silhouette
        x: -islandForm.earSize
        width: islandForm.width + islandForm.earSize * 2
        height: islandForm.height

        Rectangle {
            id: background
            x: islandForm.earSize
            width: islandForm.width
            height: islandForm.height
            topLeftRadius: islandForm.attached ? 0 : islandForm.cornerRadius
            topRightRadius: islandForm.attached ? 0 : islandForm.cornerRadius
            bottomLeftRadius: islandForm.cornerRadius
            bottomRightRadius: islandForm.cornerRadius
            color: Theme.surfaceColor
            border.width: islandForm.borderWidth
            border.color: islandForm.borderColor

            Behavior on border.color {
                ColorAnimation {
                    duration: Theme.colorTransitionDuration
                }
            }
        }

        ConcaveCorner {
            visible: islandForm.attached
            x: 0
            filledCorner: "topRight"
            radius: islandForm.earRadius
            color: Theme.surfaceColor
        }

        ConcaveCorner {
            visible: islandForm.attached
            x: silhouette.width - islandForm.earRadius
            filledCorner: "topLeft"
            radius: islandForm.earRadius
            color: Theme.surfaceColor
        }
    }

    MultiEffect {
        anchors.fill: silhouette
        source: silhouette
        shadowEnabled: true
        shadowBlur: islandForm.shadowBlur
        shadowOpacity: islandForm.shadowOpacity
        shadowVerticalOffset: islandForm.shadowVerticalOffset
    }
}
