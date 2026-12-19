import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import Revival
import qs.services

// Notification server + popups in the top right corner.
Scope {
    id: root
    property list<QtObject> popups: []

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: (n) => {
            n.tracked = true;
            if (Settings.doNotDisturb && n.urgency !== NotificationUrgency.Critical) return;
            root.popups = [n].concat(root.popups.slice(0, 3));
        }
    }

    function drop(n) { root.popups = root.popups.filter(p => p !== n) }

    PanelWindow {
        visible: root.popups.length > 0
        anchors { top: true; right: true }
        margins { top: 38; right: 10 }
        implicitWidth: 360
        implicitHeight: stack.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "revival-notifications"
        mask: Region { item: stack }

        Column {
            id: stack
            width: parent.width
            spacing: 8
            Repeater {
                model: root.popups
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    width: stack.width
                    height: body.implicitHeight + 24
                    radius: 16
                    color: Theme.panelSolid
                    border.color: modelData.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.border
                    Timer {
                        running: card.modelData.urgency !== NotificationUrgency.Critical && !hover.containsMouse
                        interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 6000
                        onTriggered: { card.modelData.expire(); root.drop(card.modelData) }
                    }
                    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true
                        onClicked: { const a = card.modelData.actions.find(x => x.identifier === "default"); if (a) a.invoke(); card.modelData.dismiss(); root.drop(card.modelData) } }
                    Row {
                        id: body
                        x: 12; y: 12; width: parent.width - 24; spacing: 10
                        IconImage {
                            width: 36; height: 36
                            source: card.modelData.image || (card.modelData.appIcon ? Quickshell.iconPath(card.modelData.appIcon, "dialog-information") : Quickshell.iconPath("dialog-information"))
                        }
                        Column {
                            width: parent.width - 46 - 20
                            spacing: 2
                            Label { width: parent.width; text: card.modelData.appName; secondary: true; font.pixelSize: Theme.fontSmall }
                            Label { width: parent.width; text: card.modelData.summary; font.weight: Font.DemiBold; wrapMode: Text.WordWrap; maximumLineCount: 2 }
                            // Strip <img> so a notification cannot make the shell fetch remote URLs.
                            Label { width: parent.width; text: card.modelData.body.replace(/<img[^>]*>/gi, ""); secondary: true; wrapMode: Text.WordWrap; maximumLineCount: 4
                                textFormat: Text.StyledText; visible: text !== "" }
                            Row {
                                spacing: 6; topPadding: 4
                                visible: card.modelData.actions.length > 0
                                Repeater {
                                    model: card.modelData.actions.filter(a => a.identifier !== "default")
                                    delegate: Button { required property var modelData; text: modelData.text; implicitHeight: 26
                                        onClicked: { modelData.invoke(); root.drop(card.modelData) } }
                                }
                            }
                        }
                    }
                    IconButton { anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 6; size: 22; icon: Icons.close
                        visible: hover.containsMouse; onClicked: { card.modelData.dismiss(); root.drop(card.modelData) } }
                }
            }
        }
    }
}
