import QtQuick
import Revival

Rectangle {
    id: m
    property string text
    property string icon: ""
    property bool danger: false
    signal clicked()
    width: parent ? parent.width : 180
    height: 30
    radius: Theme.radiusSmall
    color: ma.containsMouse ? Theme.accent : "transparent"
    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: 10; spacing: 8
        Glyph { visible: m.icon !== ""; width: 18; icon: m.icon; font.pixelSize: 15
            color: ma.containsMouse ? Theme.accentText : m.danger ? Theme.danger : Theme.text }
        Label { text: m.text; color: ma.containsMouse ? Theme.accentText : m.danger ? Theme.danger : Theme.text }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: m.clicked() }
}
