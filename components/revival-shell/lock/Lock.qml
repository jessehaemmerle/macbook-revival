import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Revival
import qs.services

// Session lock with clock and password field (PAM service "revival-lock").
Scope {
    id: lock
    property bool locked: false
    property string status: ""
    property string buffer: ""

    Connections { target: Session; function onLockRequested() { lock.locked = true } }

    PamContext {
        id: pam
        config: "revival-lock"
        configDirectory: "/etc/pam.d"
        user: Session.user
        onPamMessage: { if (responseRequired) respond(lock.buffer) }
        onCompleted: (result) => {
            if (result === PamResult.Success) { lock.locked = false; lock.status = "" }
            else lock.status = "Falsches Passwort";
            lock.buffer = "";
        }
        onError: (e) => { lock.status = "Anmeldung nicht möglich"; lock.buffer = "" }
    }

    WlSessionLock {
        locked: lock.locked
        WlSessionLockSurface {
            color: "black"
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#1B2142" }
                    GradientStop { position: 1; color: "#3A1E4A" }
                }
            }
            Image {
                anchors.fill: parent
                source: Settings.wallpaper ? "file://" + Settings.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                opacity: status === Image.Ready ? 0.55 : 0
            }
            Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.25) }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.16
                spacing: 4
                Text { anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.family: Theme.font
                    font.pixelSize: 22; font.weight: Font.Medium; text: Qt.locale("de_DE").toString(clock.date, "dddd, d. MMMM") }
                Text { anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.family: "Inter Display"
                    font.pixelSize: 96; font.weight: Font.Bold; text: Qt.formatTime(clock.date, "HH:mm") }
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: parent.height * 0.18
                spacing: 12
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; radius: 36; color: Qt.rgba(1,1,1,0.2)
                    Glyph { anchors.centerIn: parent; icon: Icons.account_circle_outline; color: "white"; font.pixelSize: 44 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Session.user; color: "white"; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Rectangle {
                    width: 260; height: 38; radius: 19
                    color: Qt.rgba(1, 1, 1, 0.18); border.color: Qt.rgba(1, 1, 1, 0.3)
                    TextInput {
                        id: pw
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; passwordCharacter: "•"
                        color: "white"; font.family: Theme.font; font.pixelSize: 16
                        focus: true
                        enabled: !pam.active
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: { lock.buffer = text; text = ""; lock.status = ""; pam.start() }
                        Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; visible: !pw.text
                            text: pam.active ? "Prüfe …" : "Passwort eingeben"; color: Qt.rgba(1,1,1,0.65); font: pw.font }
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: lock.status; color: "#FFB4BC"
                    font.family: Theme.font; font.pixelSize: 13; visible: text !== "" }
            }
        }
    }
}
