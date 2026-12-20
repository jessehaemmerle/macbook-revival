import QtQuick
import Quickshell
import Quickshell.Wayland
import Revival
import qs.services

PanelWindow {
    required property ShellScreen modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "revival-wallpaper"
    color: Theme.bg
    Image {
        id: img
        anchors.fill: parent
        source: Settings.wallpaper ? "file://" + Settings.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.slow } }
    }
    // Fallback gradient when no wallpaper file exists (e.g. development)
    Rectangle {
        anchors.fill: parent
        visible: img.status !== Image.Ready
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.dark ? "#1B2142" : "#BFD0FF" }
            GradientStop { position: 1; color: Theme.dark ? "#3A1E4A" : "#F3C6E6" }
        }
    }
}
