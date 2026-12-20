import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Revival
import qs.services

// Menu bar: logo + active app on the left, status + clock on the right.
PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: 30
    color: "transparent"
    WlrLayershell.namespace: "revival-bar"
    WlrLayershell.layer: WlrLayer.Top

    Rectangle {
        anchors.fill: parent
        color: Theme.panel
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10; anchors.rightMargin: 10
        spacing: 4

        BarButton {
            id: logo
            active: Ui.open === "power"
            onClicked: Ui.toggle("power")
            content: Glyph { icon: Icons.power; font.pixelSize: 15; color: Theme.text }
        }
        Label {
            Layout.leftMargin: 6
            text: {
                const t = ToplevelManager.activeToplevel;
                if (!t) return "Revival";
                const e = Apps.byId(t.appId);
                return e ? e.name : (t.appId || "Revival");
            }
            font.weight: Font.Bold
        }
        Loader { active: Session.hyprland; source: "Workspaces.qml"; Layout.leftMargin: 12 }
        Item { Layout.fillWidth: true }

        Repeater {
            model: SystemTray.items
            delegate: BarButton {
                required property SystemTrayItem modelData
                onClicked: modelData.activate()
                content: IconImage { implicitSize: 16; source: modelData.icon }
            }
        }
        NetworkIndicator { onClicked: Ui.toggle("control") }
        BarButton {
            visible: Audio.available
            onClicked: Ui.toggle("control")
            content: Glyph {
                font.pixelSize: 16
                icon: Audio.muted || Audio.volume === 0 ? Icons.volume_off
                    : Audio.volume < 0.34 ? Icons.volume_low : Audio.volume < 0.67 ? Icons.volume_medium : Icons.volume_high
            }
        }
        BatteryIndicator { onClicked: Ui.toggle("control") }
        BarButton {
            onClicked: Ui.toggle("control")
            active: Ui.open === "control"
            content: Label { text: clock.text; font.weight: Font.Medium }
            Clock { id: clock }
        }
    }
}
