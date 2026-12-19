import QtQuick
import QtQuick.Layouts
import Revival

Rectangle {
    id: bar
    property bool previewVisible: true
    signal togglePreview()
    function focusSearch() { search.input.forceActiveFocus(); search.input.selectAll() }
    function editPath() { pathEdit.visible = true; pathEdit.text = browser.path; pathEdit.input.forceActiveFocus(); pathEdit.input.selectAll() }
    implicitHeight: 52
    color: Theme.window

    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
        spacing: 4
        IconButton { icon: Icons.chevron_left; enabled: browser.canGoBack; opacity: enabled ? 1 : 0.35; onClicked: browser.goBack() }
        IconButton { icon: Icons.chevron_right; enabled: browser.canGoForward; opacity: enabled ? 1 : 0.35; onClicked: browser.goForward() }

        // breadcrumb path (click a segment to jump there; ⌘L to type a path)
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 6
            Row {
                id: crumbs
                visible: !pathEdit.visible
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Label { visible: browser.searching; text: browser.title; font.pixelSize: Theme.fontLarge; font.weight: Font.Bold }
                Repeater {
                    model: browser.searching ? [] : browser.crumbs
                    delegate: Row {
                        required property var modelData
                        required property int index
                        spacing: 2
                        Glyph { visible: index > 0; icon: Icons.chevron_right; color: Theme.faint; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            readonly property bool last: index === browser.crumbs.length - 1
                            width: lbl.implicitWidth + 12; height: 28; radius: Theme.radiusSmall
                            color: cm.containsMouse ? Theme.hover : "transparent"
                            Label { id: lbl; anchors.centerIn: parent; text: modelData.label
                                font.pixelSize: parent.last ? Theme.fontLarge : Theme.fontSize
                                font.weight: parent.last ? Font.Bold : Font.Normal; secondary: !parent.last }
                            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true
                                onClicked: browser.navigate(modelData.path); onDoubleClicked: bar.editPath() }
                        }
                    }
                }
            }
            TextField {
                id: pathEdit
                visible: false
                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                onAccepted: { browser.navigate(text); visible = false }
                input.onActiveFocusChanged: if (!input.activeFocus) visible = false
                input.Keys.onEscapePressed: visible = false
            }
        }

        IconButton { icon: Icons.plus; tooltip: "Neuer Ordner"; visible: !browser.inTrash; onClicked: browser.newFolder() }
        Rectangle {
            width: 66; height: 30; radius: Theme.radiusSmall; color: Theme.raised; border.color: Theme.border
            Row {
                anchors.centerIn: parent
                IconButton { size: 28; icon: Icons.view_grid_outline; active: browser.viewMode === "grid"; onClicked: browser.viewMode = "grid" }
                IconButton { size: 28; icon: Icons.view_list_outline; active: browser.viewMode === "list"; onClicked: browser.viewMode = "list" }
            }
        }
        IconButton { icon: Icons.information_outline; active: bar.previewVisible; onClicked: bar.togglePreview() }
        TextField {
            id: search
            Layout.preferredWidth: 220
            icon: Icons.magnify
            placeholder: "Suchen"
            Timer { id: deb; interval: 250; onTriggered: browser.search(search.text) }
            input.onTextChanged: deb.restart()
            input.Keys.onEscapePressed: { search.text = ""; browser.search("") }
            Connections { target: browser; function onPathChanged() { if (!browser.searching && search.text !== "") search.text = "" } }
        }
    }
}
