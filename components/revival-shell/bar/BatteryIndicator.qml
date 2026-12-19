import QtQuick
import Quickshell.Services.UPower
import Revival

BarButton {
    readonly property var dev: UPower.displayDevice
    readonly property real pct: !dev ? 0 : (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage)
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
    visible: dev && dev.isLaptopBattery && dev.isPresent
    content: Row {
        spacing: 4
        Label { text: Math.round(pct * 100) + " %"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.fontSmall + 1 }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 17
            color: pct < 0.15 && !charging ? Theme.danger : Theme.text
            icon: charging ? Icons.battery_charging
                : [Icons.battery_10, Icons.battery_20, Icons.battery_30, Icons.battery_40, Icons.battery_50,
                   Icons.battery_60, Icons.battery_70, Icons.battery_80, Icons.battery_90, Icons.battery][Math.max(0, Math.min(9, Math.round(pct * 10) - 1))]
        }
    }
}
