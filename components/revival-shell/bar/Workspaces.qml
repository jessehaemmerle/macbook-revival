import QtQuick
import Quickshell.Hyprland
import Revival

// Hyprland workspace dots (only loaded under Hyprland).
Row {
    spacing: 5
    Repeater {
        model: Hyprland.workspaces
        delegate: Rectangle {
            required property HyprlandWorkspace modelData
            visible: modelData.id > 0
            anchors.verticalCenter: parent.verticalCenter
            width: modelData.focused ? 18 : 7; height: 7; radius: 3.5
            color: modelData.focused ? Theme.text : Theme.faint
            Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: modelData.activate() }
        }
    }
}
