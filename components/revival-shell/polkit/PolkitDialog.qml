import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import Revival

// Administrator password prompt (polkit agent), e.g. for firmware import or installing.
Scope {
    PolkitAgent { id: agent }

    PanelWindow {
        readonly property var flow: agent.flow
        visible: agent.isActive && flow !== null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 0.35)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "revival-polkit"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: if (visible) pw.input.forceActiveFocus()

        Rectangle {
            anchors.centerIn: parent
            width: 400; height: col.implicitHeight + 40
            radius: 20; color: Theme.panelSolid; border.color: Theme.border
            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                spacing: 10
                Glyph { Layout.alignment: Qt.AlignHCenter; icon: Icons.shield_lock_outline; font.pixelSize: 40; color: Theme.accent }
                Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Administrator-Rechte nötig"
                    font.pixelSize: Theme.fontLarge; font.weight: Font.Bold }
                Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; elide: Text.ElideNone
                    secondary: true; text: agent.flow ? agent.flow.message : "" }
                TextField {
                    id: pw
                    Layout.fillWidth: true
                    password: !(agent.flow && agent.flow.responseVisible)
                    placeholder: agent.flow && agent.flow.inputPrompt ? agent.flow.inputPrompt.replace(/:\s*$/, "") : "Passwort"
                    onAccepted: { agent.flow.submit(text); text = "" }
                }
                Label { visible: agent.flow && (agent.flow.failed || agent.flow.supplementaryIsError)
                    text: agent.flow && agent.flow.supplementaryMessage ? agent.flow.supplementaryMessage : "Falsches Passwort"
                    color: Theme.danger; Layout.alignment: Qt.AlignHCenter }
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    Button { text: "Abbrechen"; onClicked: agent.flow.cancelAuthenticationRequest() }
                    Button { text: "Bestätigen"; primary: true; onClicked: { agent.flow.submit(pw.text); pw.text = "" } }
                }
            }
        }
    }
}
