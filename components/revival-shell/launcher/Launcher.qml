import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Revival
import qs.services
import "fuzzy.js" as Fuzzy

// Spotlight-style search: apps, files in $HOME, and a calculator.
PanelWindow {
    id: win
    visible: Ui.open === "launcher"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "revival-launcher"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string query: ""
    property int current: 0
    property var files: []

    readonly property var calc: {
        const q = query.trim().replace(/,/g, ".").replace(/\^/g, "**").replace(/×/g, "*").replace(/÷/g, "/");
        if (!/^[\d\s.+\-*/()%]+$/.test(q) || !/[+\-*/%]/.test(q) || !/\d/.test(q)) return null;
        try {
            const v = Function('"use strict"; return (' + q + ')')();
            if (typeof v !== "number" || !isFinite(v)) return null;
            return Number.isInteger(v) ? v.toString() : (+v.toFixed(10)).toString().replace(".", ",");
        } catch (e) { return null }
    }
    readonly property var appResults: {
        if (!query.trim()) {
            const pinned = Settings.pinned.map(id => Apps.byId(id)).filter(e => e);
            return pinned.concat(Apps.all.filter(e => pinned.indexOf(e) < 0)).slice(0, 8);
        }
        return Fuzzy.rank(query, Apps.all, 7);
    }
    readonly property var results: {
        const r = [];
        if (calc !== null) r.push({ kind: "calc", title: calc, subtitle: "Ergebnis – Eingabetaste kopiert es" });
        for (const e of appResults) r.push({ kind: "app", entry: e, title: e.name, subtitle: e.genericName || e.comment || "Programm" });
        for (const f of files) r.push({ kind: "file", path: f, title: f.split("/").pop(), subtitle: f.replace(Quickshell.env("HOME"), "~") });
        return r;
    }

    onVisibleChanged: if (visible) { field.text = Ui.launcherQuery; Ui.launcherQuery = ""; current = 0; field.input.forceActiveFocus() }
    Connections { target: Ui; function onLauncherQueryChanged() { if (Ui.launcherQuery !== "" && win.visible) { field.text = Ui.launcherQuery; Ui.launcherQuery = "" } } }
    onQueryChanged: { current = 0; files = []; fileTimer.restart() }

    function activate(i) {
        const r = results[i];
        if (!r) return;
        if (r.kind === "app") r.entry.execute();
        else if (r.kind === "file") Quickshell.execDetached(["xdg-open", r.path]);
        else if (r.kind === "calc") Quickshell.clipboardText = r.title.replace(",", ".");
        Ui.close();
    }

    Timer { id: fileTimer; interval: 180; onTriggered: if (win.query.trim().length >= 2) { finder.found = []; finder.running = true } }
    Process {
        id: finder
        property var found: []
        command: ["find", Quickshell.env("HOME"), "-maxdepth", "5", "-not", "-path", "*/.*",
                  "-iname", "*" + win.query.trim().replace(/[\[\]*?\\]/g, "") + "*", "-print"]
        stdout: SplitParser {
            onRead: (line) => {
                if (finder.found.length >= 6) { finder.running = false; return }
                finder.found = finder.found.concat([line]);
                win.files = finder.found;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: 640
        height: field.height + list.contentHeight + 28 + (results.length ? 8 : 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        radius: 18
        color: Theme.panelSolid
        border.color: Theme.border
        scale: win.visible ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
        MouseArea { anchors.fill: parent }   // swallow clicks

        TextField {
            id: field
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            implicitHeight: 46
            icon: Icons.magnify
            placeholder: "Suchen – Apps, Dateien, Rechnen …"
            color: "transparent"
            border.width: 0
            input.font.pixelSize: 20
            input.onTextChanged: win.query = input.text
            input.Keys.onPressed: (k) => {
                if (k.key === Qt.Key_Escape) { Ui.close(); k.accepted = true }
                else if (k.key === Qt.Key_Down || (k.key === Qt.Key_Tab)) { win.current = Math.min(win.results.length - 1, win.current + 1); k.accepted = true }
                else if (k.key === Qt.Key_Up || k.key === Qt.Key_Backtab) { win.current = Math.max(0, win.current - 1); k.accepted = true }
                else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter) { win.activate(win.current); k.accepted = true }
            }
        }
        Separator { anchors { left: parent.left; right: parent.right; top: field.bottom; topMargin: 6 } visible: results.length > 0 }
        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: field.bottom; topMargin: 14; margins: 8 }
            height: contentHeight
            interactive: false
            model: win.results
            currentIndex: win.current
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: 48
                radius: Theme.radius
                color: index === win.current ? Theme.accent : ma.containsMouse ? Theme.hover : "transparent"
                readonly property color fg: index === win.current ? Theme.accentText : Theme.text
                Item {
                    id: ic; x: 10; width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter
                    IconImage { anchors.fill: parent; visible: modelData.kind === "app"; source: modelData.kind === "app" ? Apps.iconFor(modelData.entry) : "" }
                    Glyph { anchors.centerIn: parent; visible: modelData.kind !== "app"; font.pixelSize: 24; color: row.fg
                        icon: modelData.kind === "calc" ? Icons.calculator : Icons.file_outline }
                }
                Column {
                    anchors { left: ic.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: modelData.title; color: row.fg; font.pixelSize: Theme.fontSize + 1; font.weight: Font.Medium }
                    Label { width: parent.width; text: modelData.subtitle; color: row.fg; opacity: 0.75; font.pixelSize: Theme.fontSmall }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true
                    onEntered: win.current = index; onClicked: win.activate(index) }
            }
        }
    }
}
