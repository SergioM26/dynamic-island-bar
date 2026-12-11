import QtQuick
import "../Config"
import "../Services"

Item {
    Text {
        anchors.centerIn: parent
        text: WorkspaceService.label
        color: Theme.primaryTextColor
        font.family: Theme.dataFontFamily
        font.pixelSize: Theme.workspaceFontSize
        font.weight: Font.DemiBold
    }
}
