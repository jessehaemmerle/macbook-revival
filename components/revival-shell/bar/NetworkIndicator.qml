import QtQuick
import Quickshell.Networking
import Revival

BarButton {
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var active: wifi ? wifi.networks.values.find(n => n.connected) || null : null
    visible: wifi !== null || wired !== null
    content: Glyph {
        font.pixelSize: 16
        icon: wired ? Icons.ethernet
            : !Networking.wifiEnabled ? Icons.wifi_off
            : !active ? Icons.wifi_strength_outline
            : active.signalStrength > 0.75 ? Icons.wifi_strength_4
            : active.signalStrength > 0.5 ? Icons.wifi_strength_3
            : active.signalStrength > 0.25 ? Icons.wifi_strength_2 : Icons.wifi_strength_1
    }
}
