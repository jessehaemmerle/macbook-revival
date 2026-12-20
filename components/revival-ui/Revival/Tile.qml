import QtQuick
import Revival

// Control-center tile: round icon + title + subtitle; click toggles, chevron opens details.
Rectangle {
    id: t
    property string icon
    property string title
    property string subtitle: ""
    property bool on: false
    property bool hasDetails: false
    signal clicked()
    signal detailsClicked()
    implicitHeight: 58
    radius: Theme.radius + 4
    color: ma.containsMouse ? Theme.hover : Theme.raised
    border.color: Theme.border
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked() }
    Rectangle {
        id: bubble
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 34; radius: 17
        color: t.on ? Theme.accent : (Theme.dark ? Qt.rgba(1,1,1,0.12) : Qt.rgba(0,0,0,0.08))
        Behavior on color { ColorAnimation { duration: Theme.normal } }
        Glyph { anchors.centerIn: parent; icon: t.icon; color: t.on ? Theme.accentText : Theme.text; font.pixelSize: 18 }
    }
    Column {
        anchors.left: bubble.right; anchors.leftMargin: 10
        anchors.right: chev.visible ? chev.left : parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: t.title; font.weight: Font.DemiBold }
        Label { width: parent.width; text: t.subtitle; secondary: true; font.pixelSize: Theme.fontSmall; visible: text !== "" }
    }
    IconButton { id: chev; visible: t.hasDetails; icon: Icons.chevron_right; size: 26
        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        onClicked: t.detailsClicked() }
}
