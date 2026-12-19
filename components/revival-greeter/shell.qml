//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import Revival

// Revival login screen, run by greetd inside a minimal Hyprland:
//   greetd → start-hyprland -c /etc/revival/greeter-hyprland.conf → qs -p /usr/share/revival/greeter
ShellRoot {
    id: root
    property var users: []         // [{ name, full }]
    property int selected: 0
    property string status: ""
    property bool busy: false
    readonly property string sessionCmd: Quickshell.env("REVIVAL_SESSION") || "revival-session"

    Binding { target: Theme; property: "dark"; value: true }

    FileView {
        path: "/etc/passwd"
        onLoaded: {
            root.users = text().split("\n").map(l => l.split(":"))
                .filter(f => f.length > 6 && +f[2] >= 1000 && +f[2] < 60000 && !/nologin|false/.test(f[6]))
                .map(f => ({ name: f[0], full: (f[4] || "").split(",")[0] || f[0] }));
        }
    }

    function login(password) {
        if (!users.length) return;
        busy = true; status = "";
        pending = password;
        Greetd.createSession(users[selected].name);
    }
    property string pending: ""

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) { Greetd.respond(root.pending); root.pending = "" }
            else if (error) root.status = message;
        }
        function onAuthFailure(message) { root.busy = false; root.status = "Falsches Passwort"; Greetd.cancelSession() }
        function onReadyToLaunch() { Greetd.launch(root.sessionCmd.split(" ")) }
        function onError(error) { root.busy = false; root.status = "Fehler: " + error }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property ShellScreen modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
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
                source: "file:///usr/share/revival/wallpapers/aurora-dark.png"
                fillMode: Image.PreserveAspectCrop
                opacity: status === Image.Ready ? 0.6 : 0
            }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.14
                Text { anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.family: Theme.font
                    font.pixelSize: 20; text: Qt.locale("de_DE").toString(clock.date, "dddd, d. MMMM") }
                Text { anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.family: "Inter Display"
                    font.pixelSize: 88; font.weight: Font.Bold; text: Qt.formatTime(clock.date, "HH:mm") }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: parent.height * 0.16
                spacing: 14

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 28
                    Repeater {
                        model: root.users
                        delegate: Column {
                            required property var modelData
                            required property int index
                            spacing: 8
                            opacity: index === root.selected ? 1 : 0.6
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 84; height: 84; radius: 42
                                color: Qt.rgba(1, 1, 1, index === root.selected ? 0.28 : 0.14)
                                border.color: index === root.selected ? "white" : "transparent"; border.width: 2
                                Text { anchors.centerIn: parent; text: modelData.full.charAt(0).toUpperCase(); color: "white"
                                    font.family: Theme.font; font.pixelSize: 36; font.weight: Font.DemiBold }
                                MouseArea { anchors.fill: parent; onClicked: { root.selected = index; pw.forceActiveFocus() } }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.full; color: "white"
                                font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                        }
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 280; height: 40; radius: 20
                    color: Qt.rgba(1, 1, 1, 0.18); border.color: Qt.rgba(1, 1, 1, 0.3)
                    TextInput {
                        id: pw
                        anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 40
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; passwordCharacter: "•"
                        color: "white"; font.family: Theme.font; font.pixelSize: 16
                        enabled: !root.busy
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: { root.login(text); text = "" }
                        Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; visible: !pw.text
                            text: root.busy ? "Anmelden …" : "Passwort"; color: Qt.rgba(1, 1, 1, 0.65); font: pw.font }
                    }
                    Glyph { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        icon: Icons.arrow_right; color: "white"; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { root.login(pw.text); pw.text = "" } } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.status; color: "#FFB4BC"
                    font.family: Theme.font; font.pixelSize: 13; visible: text !== "" }
            }

            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 24
                spacing: 10
                Repeater {
                    model: [{ i: Icons.restart, c: ["systemctl", "reboot"], t: "Neu starten" },
                            { i: Icons.power, c: ["systemctl", "poweroff"], t: "Ausschalten" }]
                    delegate: Rectangle {
                        required property var modelData
                        width: 44; height: 44; radius: 22; color: hm.containsMouse ? Qt.rgba(1,1,1,0.25) : Qt.rgba(1,1,1,0.12)
                        Glyph { anchors.centerIn: parent; icon: modelData.i; color: "white"; font.pixelSize: 20 }
                        MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(modelData.c) }
                    }
                }
            }
        }
    }
}
