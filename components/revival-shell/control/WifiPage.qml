import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Revival

// Wi-Fi network list with inline password entry.
ColumnLayout {
    id: page
    property var device: null
    property var pending: null   // network waiting for a password
    property string error: ""
    signal back()
    spacing: 6

    readonly property var networks: device ? device.networks.values.slice()
        .sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []

    Component.onCompleted: if (device) device.scannerEnabled = true
    onVisibleChanged: if (device) device.scannerEnabled = visible

    RowLayout {
        Layout.fillWidth: true
        IconButton { icon: Icons.chevron_left; onClicked: page.back() }
        Label { text: "WLAN"; font.pixelSize: Theme.fontLarge; font.weight: Font.Bold; Layout.fillWidth: true }
    }
    Label { visible: page.error !== ""; text: page.error; color: Theme.danger; Layout.fillWidth: true; wrapMode: Text.WordWrap }
    Label { visible: page.networks.length === 0; text: "Suche nach Netzwerken …"; secondary: true }

    Repeater {
        model: page.networks.slice(0, 12)
        delegate: Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: page.pending === modelData ? 82 : 38
            radius: Theme.radius
            color: rm.containsMouse ? Theme.hover : "transparent"
            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
            MouseArea {
                id: rm; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    page.error = "";
                    if (modelData.connected) modelData.disconnect();
                    else if (modelData.known || !row.secured) modelData.connect();
                    else page.pending = modelData;
                }
            }
            Connections {
                target: row.modelData
                function onConnectionFailed(reason) { page.error = "Verbindung zu „" + row.modelData.name + "“ fehlgeschlagen." }
            }
            RowLayout {
                x: 8; width: parent.width - 16; height: 38
                Glyph {
                    font.pixelSize: 17
                    color: modelData.connected ? Theme.accent : Theme.text
                    icon: modelData.signalStrength > 0.75 ? Icons.wifi_strength_4 : modelData.signalStrength > 0.5 ? Icons.wifi_strength_3
                        : modelData.signalStrength > 0.25 ? Icons.wifi_strength_2 : Icons.wifi_strength_1
                }
                Label { Layout.fillWidth: true; text: modelData.name; font.weight: modelData.connected ? Font.DemiBold : Font.Normal }
                Glyph { visible: row.secured; icon: Icons.lock; font.pixelSize: 13; color: Theme.subtext }
                Glyph { visible: modelData.connected; icon: Icons.check; font.pixelSize: 15; color: Theme.accent }
            }
            RowLayout {
                visible: page.pending === modelData
                x: 8; y: 40; width: parent.width - 16
                TextField { id: pw; Layout.fillWidth: true; password: true; placeholder: "Passwort"
                    onVisibleChanged: if (visible) input.forceActiveFocus()
                    onAccepted: { modelData.connectWithPsk(text); page.pending = null } }
                Button { text: "Verbinden"; primary: true; onClicked: { modelData.connectWithPsk(pw.text); page.pending = null } }
            }
        }
    }
}
