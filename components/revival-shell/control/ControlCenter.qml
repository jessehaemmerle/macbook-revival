import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Revival
import qs.services

// Control center, opened from the menu bar (top right).
PanelWindow {
    id: win
    visible: Ui.open === "control"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "revival-control"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property bool showWifi: false
    onVisibleChanged: if (!visible) showWifi = false

    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wifiNet: wifiDev ? wifiDev.networks.values.find(n => n.connected) || null : null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var player: Mpris.players.values.length ? Mpris.players.values[0] : null

    MouseArea { anchors.fill: parent; onClicked: Ui.close() }

    Rectangle {
        id: card
        anchors { top: parent.top; right: parent.right; topMargin: 38; rightMargin: 10 }
        width: 340
        height: (win.showWifi ? wifiPage.implicitHeight : main.implicitHeight) + 28
        radius: 20
        color: Theme.panelSolid
        border.color: Theme.border
        clip: true
        focus: true
        Keys.onEscapePressed: Ui.close()
        Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: main
            visible: !win.showWifi
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 10

            // Missing Wi-Fi firmware: explain instead of showing nothing.
            Card {
                visible: !win.wifiDev
                Layout.fillWidth: true
                implicitHeight: fwCol.implicitHeight + 20
                ColumnLayout {
                    id: fwCol; anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Label { text: "WLAN-Firmware fehlt"; font.weight: Font.Bold; color: Theme.warning }
                    Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; elide: Text.ElideNone; secondary: true
                        text: "Die WLAN-Firmware wird aus macOS übernommen. macOS muss dafür noch auf der SSD sein." }
                    Button { text: "Firmware aus macOS holen"; primary: true
                        onClicked: { Session.run("pkexec /usr/bin/revival-fetch-firmware"); Ui.close() } }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2; columnSpacing: 10; rowSpacing: 10
                Tile {
                    Layout.fillWidth: true
                    visible: win.wifiDev !== null
                    icon: Networking.wifiEnabled ? Icons.wifi : Icons.wifi_off
                    title: "WLAN"
                    subtitle: !Networking.wifiEnabled ? "Aus" : win.wifiNet ? win.wifiNet.name : "Nicht verbunden"
                    on: Networking.wifiEnabled
                    hasDetails: Networking.wifiEnabled
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    onDetailsClicked: win.showWifi = true
                }
                Tile {
                    Layout.fillWidth: true
                    visible: win.bt !== null
                    icon: win.bt && win.bt.enabled ? Icons.bluetooth : Icons.bluetooth_off
                    title: "Bluetooth"
                    subtitle: !win.bt || !win.bt.enabled ? "Aus"
                        : (win.bt.devices.values.filter(d => d.connected).map(d => d.name)[0] || "Ein")
                    on: win.bt !== null && win.bt.enabled
                    onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
                }
                Tile {
                    Layout.fillWidth: true
                    icon: Settings.darkMode ? Icons.weather_night : Icons.white_balance_sunny
                    title: "Dunkelmodus"
                    subtitle: Settings.darkMode ? "Ein" : "Aus"
                    on: Settings.darkMode
                    onClicked: Settings.darkMode = !Settings.darkMode
                }
                Tile {
                    Layout.fillWidth: true
                    icon: Settings.doNotDisturb ? Icons.bell_off : Icons.bell
                    title: "Nicht stören"
                    subtitle: Settings.doNotDisturb ? "Ein" : "Aus"
                    on: Settings.doNotDisturb
                    onClicked: Settings.doNotDisturb = !Settings.doNotDisturb
                }
            }

            Card {
                Layout.fillWidth: true
                implicitHeight: sliders.implicitHeight + 24
                ColumnLayout {
                    id: sliders
                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                    Label { visible: Brightness.available; text: "Bildschirm"; font.weight: Font.DemiBold }
                    Slider { visible: Brightness.available; Layout.fillWidth: true; icon: Icons.brightness_6
                        value: Brightness.value; onMoved: (v) => Brightness.set(v) }
                    Label { visible: Audio.available; text: "Ton"; font.weight: Font.DemiBold }
                    Slider { visible: Audio.available; Layout.fillWidth: true
                        icon: Audio.muted ? Icons.volume_off : Icons.volume_high
                        value: Audio.muted ? 0 : Audio.volume; onMoved: (v) => Audio.setVolume(v) }
                    Label { visible: !Audio.available && !Brightness.available; secondary: true; text: "Kein Audiogerät gefunden" }
                }
            }

            Card {
                Layout.fillWidth: true
                visible: PowerProfiles.hasPerformanceProfile !== undefined
                implicitHeight: 46
                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: [
                            { p: PowerProfile.PowerSaver, t: "Sparen", i: Icons.leaf },
                            { p: PowerProfile.Balanced, t: "Ausgewogen", i: Icons.scale_balance },
                            { p: PowerProfile.Performance, t: "Leistung", i: Icons.speedometer }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: PowerProfiles.profile === modelData.p
                            width: 100; height: 32; radius: Theme.radius
                            color: sel ? Theme.accent : pm.containsMouse ? Theme.hover : "transparent"
                            Row { anchors.centerIn: parent; spacing: 5
                                Glyph { icon: modelData.i; font.pixelSize: 14; color: sel ? Theme.accentText : Theme.text }
                                Label { text: modelData.t; color: sel ? Theme.accentText : Theme.text; font.pixelSize: Theme.fontSmall + 1 } }
                            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: PowerProfiles.profile = modelData.p }
                        }
                    }
                }
            }

            Card {
                Layout.fillWidth: true
                visible: win.player !== null
                implicitHeight: 72
                Image { id: art; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52
                    source: win.player ? win.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                Column {
                    anchors { left: art.visible ? art.right : parent.left; leftMargin: 12; right: ctrls.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: win.player ? (win.player.trackTitle || win.player.identity) : ""; font.weight: Font.DemiBold }
                    Label { width: parent.width; text: win.player ? win.player.trackArtist : ""; secondary: true }
                }
                Row {
                    id: ctrls; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    IconButton { icon: Icons.skip_previous; onClicked: win.player.previous() }
                    IconButton { icon: win.player && win.player.isPlaying ? Icons.pause : Icons.play; onClicked: win.player.togglePlaying() }
                    IconButton { icon: Icons.skip_next; onClicked: win.player.next() }
                }
            }

            Label {
                readonly property var d: UPower.displayDevice
                visible: d && d.isLaptopBattery && d.isPresent
                secondary: true
                font.pixelSize: Theme.fontSmall
                text: {
                    if (!visible) return "";
                    const p = Math.round((d.percentage > 1 ? d.percentage / 100 : d.percentage) * 100);
                    const fmt = s => Math.floor(s / 3600) + " h " + Math.round((s % 3600) / 60) + " min";
                    if (d.state === UPowerDeviceState.Charging) return "Akku " + p + " % – lädt" + (d.timeToFull > 0 ? ", voll in " + fmt(d.timeToFull) : "");
                    if (d.state === UPowerDeviceState.FullyCharged) return "Akku voll";
                    return "Akku " + p + " %" + (d.timeToEmpty > 0 ? " – noch " + fmt(d.timeToEmpty) : "");
                }
            }
        }

        WifiPage {
            id: wifiPage
            visible: win.showWifi
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            device: win.wifiDev
            onBack: win.showWifi = false
        }
    }
}
