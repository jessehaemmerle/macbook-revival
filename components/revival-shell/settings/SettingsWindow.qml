import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Revival
import qs.services

// "Einstellungen": appearance, clock, about. A normal window managed by the compositor.
FloatingWindow {
    id: win
    visible: Ui.settingsOpen
    title: "Einstellungen"
    implicitWidth: 760; implicitHeight: 520
    minimumSize: Qt.size(640, 420)
    color: Theme.window
    onVisibleChanged: if (!visible) Ui.settingsOpen = false

    property var wallpapers: []
    Process {
        running: win.visible
        command: ["sh", "-c", "ls -1 /usr/share/revival/wallpapers/*.png \"$HOME\"/Bilder/*.jpg \"$HOME\"/Bilder/*.png 2>/dev/null | head -40"]
        stdout: StdioCollector { onStreamFinished: win.wallpapers = text.trim().split("\n").filter(x => x) }
    }
    Process {
        id: info
        running: win.visible && Ui.settingsPage === "about"
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; echo \"Revival OS $(cat /usr/share/revival/version 2>/dev/null) (Basis: ${PRETTY_NAME:-Arch Linux})\"; cat /sys/class/dmi/id/product_name 2>/dev/null || echo unbekannt; grep -m1 'model name' /proc/cpuinfo | cut -d: -f2; awk '/MemTotal/{printf \"%.0f GB\\n\", $2/1048576}' /proc/meminfo; uname -r; df -h / | awk 'NR==2{print $4\" frei von \"$2}'"]
        stdout: StdioCollector { onStreamFinished: aboutText.lines = text.trim().split("\n") }
    }

    Rectangle {
        id: side
        width: 200; height: parent.height
        color: Theme.sidebar
        Column {
            anchors.fill: parent; anchors.margins: 10; anchors.topMargin: 16
            spacing: 2
            Repeater {
                model: [
                    { id: "appearance", t: "Darstellung", i: Icons.white_balance_sunny },
                    { id: "clock", t: "Datum & Uhrzeit", i: Icons.cog },
                    { id: "about", t: "Über Revival OS", i: Icons.information_outline }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: parent.width; height: 34; radius: Theme.radiusSmall
                    color: Ui.settingsPage === modelData.id ? Theme.selection : sm.containsMouse ? Theme.hover : "transparent"
                    Row { x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                        Glyph { width: 18; icon: modelData.i; font.pixelSize: 15; color: Theme.accent }
                        Label { text: modelData.t } }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: Ui.settingsPage = modelData.id }
                }
            }
        }
    }

    Item {
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 24 }

        ColumnLayout {
            visible: Ui.settingsPage === "appearance"
            anchors.fill: parent; spacing: 14
            Label { text: "Darstellung"; font.pixelSize: Theme.fontTitle; font.weight: Font.Bold }
            RowLayout {
                spacing: 14
                Repeater {
                    model: [{ d: false, t: "Hell" }, { d: true, t: "Dunkel" }]
                    delegate: Column {
                        required property var modelData
                        spacing: 6
                        Rectangle {
                            width: 132; height: 84; radius: Theme.radius
                            color: modelData.d ? "#1C1D23" : "#F3F4F8"
                            border.width: Settings.darkMode === modelData.d ? 3 : 1
                            border.color: Settings.darkMode === modelData.d ? Theme.accent : Theme.border
                            Rectangle { x: 10; y: 10; width: 70; height: 8; radius: 4; color: modelData.d ? "#3A3C46" : "#D9DBE3" }
                            Rectangle { x: 10; y: 26; width: 110; height: 46; radius: 6; color: modelData.d ? "#2A2B33" : "#FFFFFF" }
                            MouseArea { anchors.fill: parent; onClicked: Settings.darkMode = modelData.d }
                        }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t }
                    }
                }
            }
            Label { text: "Hintergrundbild"; font.weight: Font.DemiBold; Layout.topMargin: 6 }
            GridView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                cellWidth: 150; cellHeight: 100
                model: win.wallpapers
                delegate: Item {
                    required property string modelData
                    width: 150; height: 100
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 6; radius: Theme.radius
                        color: "transparent"
                        border.width: Settings.wallpaper === modelData ? 3 : 0
                        border.color: Theme.accent
                        Image { anchors.fill: parent; anchors.margins: 3; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 280; asynchronous: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.wallpaper = modelData }
                    }
                }
                Label { visible: win.wallpapers.length === 0; text: "Keine Bilder gefunden. Lege Bilder in „Bilder“ ab."; secondary: true }
            }
        }

        ColumnLayout {
            visible: Ui.settingsPage === "clock"
            anchors.left: parent.left; anchors.right: parent.right; spacing: 14
            Label { text: "Datum & Uhrzeit"; font.pixelSize: Theme.fontTitle; font.weight: Font.Bold }
            RowLayout { Layout.fillWidth: true
                Label { text: "24-Stunden-Format"; Layout.fillWidth: true }
                Toggle { checked: Settings.clock24h; onToggled: (c) => Settings.clock24h = c } }
            RowLayout { Layout.fillWidth: true
                Label { text: "Sekunden anzeigen"; Layout.fillWidth: true }
                Toggle { checked: Settings.showSeconds; onToggled: (c) => Settings.showSeconds = c } }
            Label { secondary: true; Layout.fillWidth: true; wrapMode: Text.WordWrap; elide: Text.ElideNone
                text: "Die Uhrzeit wird automatisch über das Internet gestellt. Zeitzone ändern: Terminal öffnen und „timedatectl set-timezone Europe/Berlin“ eingeben." }
        }

        ColumnLayout {
            visible: Ui.settingsPage === "about"
            anchors.left: parent.left; anchors.right: parent.right; spacing: 10
            Rectangle { Layout.alignment: Qt.AlignHCenter; width: 84; height: 84; radius: 22
                gradient: Gradient { GradientStop { position: 0; color: "#7AA2FF" } GradientStop { position: 1; color: "#B25BFF" } }
                Label { anchors.centerIn: parent; text: "R"; color: "white"; font.pixelSize: 44; font.weight: Font.Black } }
            Label { Layout.alignment: Qt.AlignHCenter; text: "Revival OS"; font.pixelSize: Theme.fontTitle + 4; font.weight: Font.Bold }
            Label { Layout.alignment: Qt.AlignHCenter; secondary: true; text: "Ein zweites Leben für dein MacBook" }
            Grid {
                id: aboutText
                property var lines: []
                Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 12
                columns: 1; rowSpacing: 6
                Repeater {
                    model: ["System", "Modell", "Prozessor", "Arbeitsspeicher", "Kernel", "Speicherplatz"]
                    delegate: Item {
                        required property string modelData
                        required property int index
                        implicitWidth: 340; implicitHeight: 20
                        Label { text: modelData; secondary: true; width: 120; horizontalAlignment: Text.AlignRight }
                        Label { x: 136; width: 220; text: (aboutText.lines[index] || "–").trim() }
                    }
                }
            }
        }
    }
}
