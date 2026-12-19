import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import Revival

Window {
    id: win
    width: 1040; height: 660
    minimumWidth: 640; minimumHeight: 400
    visible: true
    title: browser.title + " – Dateien"
    color: Theme.window

    Binding { target: Theme; property: "dark"; value: sharedSettings.darkMode }

    property bool showPreview: true
    property int current: -1          // row with keyboard focus / last clicked
    property string toast: ""

    Connections {
        target: browser
        function onError(msg) { win.toast = msg; toastTimer.restart() }
        function onPathChanged() { win.current = -1 }
    }
    Timer { id: toastTimer; interval: 4000; onTriggered: win.toast = "" }

    // keyboard shortcuts (⌘ acts as Ctrl system-wide)
    Shortcut { sequence: StandardKey.Copy; onActivated: browser.copy() }
    Shortcut { sequence: StandardKey.Cut; onActivated: browser.cut() }
    Shortcut { sequence: StandardKey.Paste; onActivated: browser.paste() }
    Shortcut { sequence: StandardKey.SelectAll; onActivated: browser.selectAll() }
    Shortcut { sequences: ["Delete", "Ctrl+Backspace"]; onActivated: browser.moveToTrash() }
    Shortcut { sequence: "Shift+Delete"; onActivated: browser.deletePermanently() }
    Shortcut { sequences: ["Alt+Left", "Ctrl+["]; onActivated: browser.goBack() }
    Shortcut { sequences: ["Alt+Right", "Ctrl+]"]; onActivated: browser.goForward() }
    Shortcut { sequences: ["Alt+Up", "Ctrl+Up", "Backspace"]; onActivated: browser.goUp() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: browser.newFolder() }
    Shortcut { sequence: "Ctrl+H"; onActivated: browser.showHidden = !browser.showHidden }
    Shortcut { sequence: StandardKey.Find; onActivated: toolbar.focusSearch() }
    Shortcut { sequence: "Ctrl+L"; onActivated: toolbar.editPath() }
    Shortcut { sequences: ["F2"]; onActivated: if (win.current >= 0) content.startRename(win.current) }
    Shortcut { sequence: "Ctrl+1"; onActivated: browser.viewMode = "grid" }
    Shortcut { sequence: "Ctrl+2"; onActivated: browser.viewMode = "list" }
    Shortcut { sequence: "Ctrl+I"; onActivated: win.showPreview = !win.showPreview }
    Shortcut { sequence: "F5"; onActivated: browser.refresh() }
    Shortcut { sequence: "Ctrl+N"; onActivated: Qt.openUrlExternally("file://" + browser.path) }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Sidebar { Layout.fillHeight: true; Layout.preferredWidth: 210 }
        Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 0
            Toolbar { id: toolbar; Layout.fillWidth: true; previewVisible: win.showPreview; onTogglePreview: win.showPreview = !win.showPreview }
            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
            TrashBar { Layout.fillWidth: true; visible: browser.inTrash }
            FileView { id: content; Layout.fillWidth: true; Layout.fillHeight: true }
            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
            Rectangle {
                Layout.fillWidth: true; height: 28; color: Theme.sidebar
                Row {
                    anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    BusyDot { visible: browser.busy; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: browser.status; secondary: true; font.pixelSize: Theme.fontSmall }
                }
            }
        }
        Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border; visible: preview.visible }
        PreviewPane { id: preview; Layout.fillHeight: true; Layout.preferredWidth: 260; visible: win.showPreview; row: win.current }
    }

    Rectangle {
        visible: win.toast !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 44
        width: Math.min(parent.width - 40, toastText.implicitWidth + 32); height: 38; radius: 19
        color: Theme.panelSolid; border.color: Theme.danger
        Label { id: toastText; anchors.centerIn: parent; text: win.toast; width: parent.width - 32; horizontalAlignment: Text.AlignHCenter }
    }
}
