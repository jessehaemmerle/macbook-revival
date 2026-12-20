import QtQuick
import Quickshell
import Quickshell.Wayland
import Revival
import qs.services

// Volume / brightness pill shown briefly after a key press.
Scope {
    id: osd
    property string kind: "volume"
    property bool shown: false
    function show(k) { kind = k; shown = true; hide.restart() }

    Connections { target: Audio; function onChanged() { osd.show("volume") } }
    Connections { target: Brightness; function onChanged() { osd.show("brightness") } }
    Timer { id: hide; interval: 1300; onTriggered: osd.shown = false }

    PanelWindow {
        visible: osd.shown
        anchors.bottom: true
        margins.bottom: 110
        implicitWidth: 260; implicitHeight: 52
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "revival-osd"
        mask: Region {}
        Rectangle {
            anchors.fill: parent; radius: 26
            color: Theme.panelSolid; border.color: Theme.border
            readonly property real v: osd.kind === "volume" ? (Audio.muted ? 0 : Audio.volume) : Brightness.value
            Glyph { id: g; x: 16; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 20
                icon: osd.kind === "brightness" ? Icons.brightness_6 : (Audio.muted ? Icons.volume_off : Icons.volume_high) }
            Rectangle {
                anchors { left: g.right; leftMargin: 12; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                height: 6; radius: 3; color: Theme.raised
                Rectangle { height: parent.height; radius: 3; color: Theme.text; width: parent.width * Math.max(0, Math.min(1, parent.parent.v))
                    Behavior on width { NumberAnimation { duration: Theme.fast } } }
            }
        }
    }
}
