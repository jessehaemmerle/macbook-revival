import QtQuick
import QtQuick.Layouts
import Revival

Rectangle {
    implicitHeight: 46
    color: Theme.sidebar
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10
        Label { Layout.fillWidth: true; secondary: true; text: "Objekte im Papierkorb. „Wiederherstellen“ legt sie an ihren alten Ort zurück." }
        Button { text: "Wiederherstellen"; enabled_: browser.selectedRows().length > 0 || true; onClicked: browser.restore() }
        Button { text: "Papierkorb leeren"; icon: Icons.delete_outline; onClicked: confirm.visible = true }
    }
    Rectangle {
        id: confirm
        visible: false
        anchors.fill: parent; color: Theme.sidebar
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10
            Label { Layout.fillWidth: true; text: "Alle Objekte endgültig löschen? Das kann nicht rückgängig gemacht werden."; color: Theme.danger }
            Button { text: "Abbrechen"; onClicked: confirm.visible = false }
            Button { text: "Endgültig löschen"; primary: true; onClicked: { browser.emptyTrash(); confirm.visible = false } }
        }
    }
}
