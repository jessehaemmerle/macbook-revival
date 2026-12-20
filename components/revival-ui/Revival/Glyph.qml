import QtQuick
import Revival

// An icon from Icons.*, drawn with the symbol font.
Text {
    property alias icon: g.text
    id: g
    font.family: Theme.iconFont
    font.pixelSize: 16
    color: Theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
