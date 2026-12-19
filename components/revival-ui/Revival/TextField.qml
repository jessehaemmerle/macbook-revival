import QtQuick
import Revival

// Single-line input with placeholder and optional leading icon.
Rectangle {
    id: f
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property string icon: ""
    property bool password: false
    signal accepted()
    implicitHeight: 36; implicitWidth: 260
    radius: Theme.radius
    color: Theme.raised
    border.color: input.activeFocus ? Theme.accent : Theme.border
    border.width: input.activeFocus ? 2 : 1
    Glyph { id: ic; visible: f.icon !== ""; icon: f.icon; color: Theme.subtext
        x: 10; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17 }
    TextInput {
        id: input
        anchors.left: ic.visible ? ic.right : parent.left; anchors.leftMargin: 10
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text; selectionColor: Theme.selection; selectedTextColor: Theme.text
        font.family: Theme.font; font.pixelSize: Theme.fontSize + 1
        echoMode: f.password ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        clip: true
        onAccepted: f.accepted()
        Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: f.placeholder
            color: Theme.faint; font: input.font; visible: !input.text && !input.preeditText }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: (m) => { input.forceActiveFocus(); m.accepted = false } }
}
