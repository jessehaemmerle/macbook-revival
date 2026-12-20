import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Revival
import qs.services

// Bottom dock: launcher button, pinned apps, then running apps that are not pinned.
PanelWindow {
    id: dock
    required property ShellScreen modelData
    screen: modelData
    anchors.bottom: true
    margins.bottom: 8
    implicitWidth: pill.width + 40      // room for the magnified icon + tooltip
    implicitHeight: 96
    exclusiveZone: 72
    color: "transparent"
    WlrLayershell.namespace: "revival-dock"
    mask: Region { item: pill }

    readonly property var pinnedEntries: Settings.pinned.map(id => Apps.byId(id)).filter(e => e)
    readonly property var runningExtra: {
        const seen = new Set(pinnedEntries.map(e => e.id));
        const out = [];
        for (const t of ToplevelManager.toplevels.values) {
            const e = Apps.byId(t.appId);
            if (e && !seen.has(e.id)) { seen.add(e.id); out.push(e) }
        }
        return out;
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        height: 64
        width: row.width + 16
        radius: 20
        color: Theme.panel
        border.color: Theme.border

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            DockItem {
                iconSource: ""
                glyph: Icons.apps
                label: "Apps"
                onActivated: Ui.toggle("launcher")
            }
            Repeater {
                model: dock.pinnedEntries
                delegate: DockItem {
                    required property var modelData
                    entry: modelData
                }
            }
            Rectangle { visible: dock.runningExtra.length > 0; width: 1; height: 40; anchors.verticalCenter: parent.verticalCenter; color: Theme.border }
            Repeater {
                model: dock.runningExtra
                delegate: DockItem {
                    required property var modelData
                    entry: modelData
                }
            }
        }
    }
}
