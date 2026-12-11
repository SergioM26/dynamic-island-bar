import Quickshell
import Quickshell.Wayland
import QtQuick
import "Components"
import "Config"

// Rounds the four corners of every screen. Each corner is its own small,
// input-transparent layer surface, so nothing else on screen is covered.
Variants {
    model: Settings.roundedScreenCorners ? Quickshell.screens : []

    Component {
        Scope {
            id: screenScope
            required property var modelData

            Variants {
                model: ["topLeft", "topRight", "bottomLeft", "bottomRight"]

                Component {
                    PanelWindow {
                        id: cornerWindow
                        required property string modelData

                        screen: screenScope.modelData
                        color: "transparent"
                        anchors {
                            top: cornerWindow.modelData.startsWith("top")
                            bottom: cornerWindow.modelData.startsWith("bottom")
                            left: cornerWindow.modelData.endsWith("Left")
                            right: cornerWindow.modelData.endsWith("Right")
                        }
                        implicitWidth: Theme.screenCornerRadius
                        implicitHeight: Theme.screenCornerRadius
                        exclusionMode: ExclusionMode.Ignore
                        WlrLayershell.layer: WlrLayer.Top
                        WlrLayershell.namespace: "dibar-corner"
                        mask: Region {}

                        ConcaveCorner {
                            filledCorner: cornerWindow.modelData
                            radius: Theme.screenCornerRadius
                            color: Theme.surfaceColor
                        }
                    }
                }
            }
        }
    }
}
