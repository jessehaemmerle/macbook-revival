import QtQuick
import QtQuick.Controls.Basic as C
import Revival

C.Menu {
    id: m
    property int row: -1
    readonly property bool onItem: row >= 0
    padding: 6
    background: Rectangle { implicitWidth: 230; radius: Theme.radius; color: Theme.panelSolid; border.color: Theme.border }
    delegate: C.MenuItem {
        id: mi
        implicitHeight: visible ? 30 : 0
        contentItem: Label { text: mi.text; leftPadding: 6; color: mi.highlighted ? Theme.accentText : Theme.text }
        background: Rectangle { radius: Theme.radiusSmall; color: mi.highlighted ? Theme.accent : "transparent" }
    }
    C.Action { text: "Öffnen"; enabled: m.onItem && !browser.inTrash; onTriggered: browser.activate(m.row) }
    C.Action { text: "Wiederherstellen"; enabled: m.onItem && browser.inTrash; onTriggered: browser.restore() }
    C.MenuSeparator { contentItem: Rectangle { implicitHeight: 1; color: Theme.border } }
    C.Action { text: "Kopieren"; enabled: m.onItem && !browser.inTrash; onTriggered: browser.copy() }
    C.Action { text: "Ausschneiden"; enabled: m.onItem && !browser.inTrash; onTriggered: browser.cut() }
    C.Action { text: "Einfügen"; enabled: browser.canPaste; onTriggered: browser.paste() }
    C.Action { text: "Umbenennen …"; enabled: m.onItem && !browser.inTrash; onTriggered: root.startRename(m.row) }
    C.MenuSeparator { contentItem: Rectangle { implicitHeight: 1; color: Theme.border } }
    C.Action { text: "Neuer Ordner"; enabled: !browser.inTrash; onTriggered: browser.newFolder() }
    C.Action { text: "Im Terminal öffnen"; enabled: !browser.inTrash; onTriggered: browser.openTerminal() }
    C.Action { text: browser.showHidden ? "Versteckte Dateien ausblenden" : "Versteckte Dateien zeigen"; onTriggered: browser.showHidden = !browser.showHidden }
    C.MenuSeparator { contentItem: Rectangle { implicitHeight: 1; color: Theme.border } }
    C.Action { text: browser.inTrash ? "Endgültig löschen" : "In den Papierkorb"; enabled: m.onItem; onTriggered: browser.moveToTrash() }
}
