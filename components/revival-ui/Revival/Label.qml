import QtQuick
import Revival

Text {
    property bool secondary: false
    color: secondary ? Theme.subtext : Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
