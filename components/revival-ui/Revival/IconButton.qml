import QtQuick
import Revival

Rectangle {
    id: b
    property string icon
    property int size: 30
    property color iconColor: Theme.text
    property bool active: false
    property string tooltip: ""
    signal clicked()
    signal rightClicked()
    implicitWidth: size; implicitHeight: size
    radius: Theme.radiusSmall
    color: active ? Theme.selection : ma.pressed ? Theme.pressed : ma.containsMouse ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Glyph { anchors.centerIn: parent; icon: b.icon; color: b.iconColor; font.pixelSize: Math.round(b.size * 0.55) }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => m.button === Qt.RightButton ? b.rightClicked() : b.clicked() }
}
