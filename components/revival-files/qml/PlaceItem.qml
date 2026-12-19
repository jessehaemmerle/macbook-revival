import QtQuick
import Revival

Rectangle {
    id: it
    property var place
    readonly property bool current: browser.path === place.path && !browser.searching
    width: parent ? parent.width : 190; height: 32; radius: Theme.radiusSmall
    color: current ? Theme.selection : drop.containsDrag ? Theme.hover : ma.containsMouse ? Theme.hover : "transparent"
    Row {
        x: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 10
        Glyph { width: 20; icon: Icons[it.place.icon] || Icons.folder_outline; color: Theme.accent; font.pixelSize: 17 }
        Label { text: it.place.label; width: it.width - 46 }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: browser.navigate(it.place.path) }
    DropArea {
        id: drop; anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: (d) => {
            if (it.place.kind === "trash") { browser.moveToTrash() }
            else browser.dropFiles(d.urls.join("\n"), it.place.path)
            d.accept()
        }
    }
}
