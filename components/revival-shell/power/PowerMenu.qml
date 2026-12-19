import QtQuick
import Quickshell
import Quickshell.Wayland
import Revival
import qs.services
import qs.common

// Menu behind the power button at the top left of the menu bar.
PanelWindow {
    visible: Ui.open === "power"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "revival-menu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    Rectangle {
        x: 8; y: 34
        width: 240; height: col.implicitHeight + 12
        radius: Theme.radius + 2
        color: Theme.panelSolid; border.color: Theme.border
        focus: true
        Keys.onEscapePressed: Ui.close()
        Column {
            id: col; anchors.fill: parent; anchors.margins: 6; spacing: 1
            MenuItem { icon: Icons.information_outline; text: "Über Revival OS"
                onClicked: { Ui.close(); Ui.openSettings("about") } }
            MenuItem { icon: Icons.cog; text: "Einstellungen …"; onClicked: { Ui.close(); Ui.openSettings("appearance") } }
            Separator { width: parent.width; height: 1 }
            MenuItem { icon: Icons.lock; text: "Sperren"; onClicked: { Ui.close(); Session.lock() } }
            MenuItem { icon: Icons.sleep; text: "Ruhezustand"; onClicked: { Ui.close(); Session.suspend() } }
            MenuItem { icon: Icons.logout; text: "Abmelden"; visible: !Session.live; onClicked: Session.logout() }
            Separator { width: parent.width; height: 1 }
            MenuItem { icon: Icons.restart; text: "Neu starten"; onClicked: Session.reboot() }
            MenuItem { icon: Icons.power; text: "Ausschalten"; danger: true; onClicked: Session.poweroff() }
        }
    }
}
