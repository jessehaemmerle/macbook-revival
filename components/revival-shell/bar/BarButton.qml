import QtQuick
import Revival

// Hoverable pill in the menu bar wrapping arbitrary content.
Rectangle {
    id: b
    default property alias content: holder.data
    property bool active: false
    signal clicked()
    implicitHeight: 22
    implicitWidth: holder.childrenRect.width + 14
    radius: 6
    color: active ? Theme.hover : ma.containsMouse ? Theme.raised : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Item { id: holder; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}
