import QtQuick
import Quickshell
import Quickshell.Widgets
import Revival
import qs.services
import qs.common

Item {
    id: it
    property var entry: null
    property string iconSource: entry ? Apps.iconFor(entry) : ""
    property string glyph: ""
    property string label: entry ? entry.name : ""
    readonly property var windows: Apps.windowsFor(entry)
    signal activated()
    width: 48; height: 48
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    onActivated: if (entry) Apps.launchOrFocus(entry)

    Item {
        id: icon
        width: 44; height: 44
        anchors.centerIn: parent
        scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.18 : 1
        transformOrigin: Item.Bottom
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
        IconImage { anchors.fill: parent; source: it.iconSource; visible: it.iconSource !== "" }
        Rectangle {
            anchors.fill: parent; radius: 12; visible: it.glyph !== ""
            gradient: Gradient {
                GradientStop { position: 0; color: "#7AA2FF" }
                GradientStop { position: 1; color: "#5B5BFF" }
            }
            Glyph { anchors.centerIn: parent; icon: it.glyph; color: "white"; font.pixelSize: 24 }
        }
    }
    Rectangle {
        visible: it.windows.length > 0
        width: 4; height: 4; radius: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom; anchors.topMargin: 2
        color: Theme.text
    }
    Rectangle {
        id: tip
        visible: ma.containsMouse && !menu.visible
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top; anchors.bottomMargin: 14
        width: tipText.width + 18; height: 24; radius: 7
        color: Theme.panelSolid; border.color: Theme.border
        Label { id: tipText; anchors.centerIn: parent; text: it.label; font.pixelSize: Theme.fontSmall + 1 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton && it.entry) menu.visible = true;
            else if (m.button === Qt.MiddleButton && it.entry) it.entry.execute();
            else it.activated();
        }
    }
    PopupWindow {
        id: menu
        anchor.item: it
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: -8
        implicitWidth: 200
        implicitHeight: col.implicitHeight + 12
        color: "transparent"
        grabFocus: true
        Rectangle {
            anchors.fill: parent; radius: Theme.radius; color: Theme.panelSolid; border.color: Theme.border
            Column {
                id: col; anchors.fill: parent; anchors.margins: 6
                MenuItem { text: "Neues Fenster"; onClicked: { it.entry.execute(); menu.visible = false } }
                MenuItem {
                    text: it.entry && Settings.pinned.indexOf(it.entry.id) >= 0 ? "Aus dem Dock entfernen" : "Im Dock behalten"
                    onClicked: { Settings.togglePinned(it.entry.id); menu.visible = false }
                }
                MenuItem { visible: it.windows.length > 0; text: "Beenden"
                    onClicked: { it.windows.forEach(w => w.close()); menu.visible = false } }
            }
        }
    }
}
