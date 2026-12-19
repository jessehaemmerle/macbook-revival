import QtQuick
import QtQuick.Layouts
import Revival

// Details of the selected item: big icon or image, facts, text preview.
Rectangle {
    id: pane
    property int row: -1
    property var info: ({})
    color: Theme.sidebar
    function reload() { info = row >= 0 ? browser.info(row) : {} }
    onRowChanged: reload()
    Connections { target: browser; function onPathChanged() { pane.info = {} } function onBusyChanged() { pane.reload() } }

    Label { anchors.centerIn: parent; visible: !pane.info.name; text: "Nichts ausgewählt"; secondary: true }

    Flickable {
        anchors.fill: parent; anchors.margins: 16
        visible: !!pane.info.name
        contentHeight: col.implicitHeight
        clip: true
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 10
            Item {
                Layout.fillWidth: true; Layout.preferredHeight: 160
                Image { anchors.centerIn: parent; width: 112; height: 112; visible: !img.visible
                    source: pane.info.icon ? "image://icon/" + pane.info.icon : ""; sourceSize: Qt.size(112, 112) }
                Image { id: img; anchors.fill: parent; visible: pane.info.isImage === true && status === Image.Ready
                    source: pane.info.isImage ? "file://" + encodeURI(pane.info.path) : ""; fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(480, 480); asynchronous: true }
            }
            Label { Layout.fillWidth: true; text: pane.info.name || ""; font.pixelSize: Theme.fontLarge; font.weight: Font.Bold
                wrapMode: Text.WrapAnywhere; maximumLineCount: 3; horizontalAlignment: Text.AlignHCenter }
            Label { Layout.fillWidth: true; text: pane.info.kind || ""; secondary: true; horizontalAlignment: Text.AlignHCenter }
            Separator { Layout.fillWidth: true; Layout.topMargin: 4 }
            Repeater {
                model: [
                    { k: "Größe", v: pane.info.isDir ? pane.info.items : pane.info.size },
                    { k: "Geändert", v: pane.info.modified },
                    { k: "Ursprung", v: pane.info.origin },
                    { k: "Ort", v: pane.info.path ? pane.info.path.substring(0, pane.info.path.lastIndexOf("/")) : "" }
                ]
                delegate: RowLayout {
                    required property var modelData
                    visible: !!modelData.v
                    Layout.fillWidth: true
                    Label { text: modelData.k; secondary: true; Layout.preferredWidth: 70 }
                    Label { text: modelData.v || ""; Layout.fillWidth: true; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone }
                }
            }
            Rectangle {
                visible: !!pane.info.text
                Layout.fillWidth: true; Layout.preferredHeight: Math.min(260, pre.implicitHeight + 20)
                radius: Theme.radius; color: Theme.raised; border.color: Theme.border; clip: true
                Text { id: pre; x: 10; y: 10; width: parent.width - 20; text: pane.info.text || ""; color: Theme.subtext
                    font.family: Theme.monoFont; font.pixelSize: 11; wrapMode: Text.WrapAnywhere }
            }
        }
    }
}
