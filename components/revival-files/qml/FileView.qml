import QtQuick
import QtQuick.Controls.Basic as C
import Revival

// Grid or list of the current folder, with selection, rename, drag & drop and context menu.
Item {
    id: root
    property int renaming: -1
    function startRename(row) { renaming = row }

    Connections { target: browser; function onRenameRequested(row) { root.renaming = row } }
    Connections { target: browser; function onPathChanged() { root.renaming = -1 } }

    function click(row, mouse) {
        root.forceActiveFocus();
        browser.select(row, mouse.modifiers & Qt.ControlModifier, mouse.modifiers & Qt.ShiftModifier);
        win.current = row;
    }
    function contextMenu(row, x, y) {
        if (row >= 0 && browser.selectedRows().indexOf(row) < 0) browser.select(row, false, false);
        if (row < 0) browser.select(-1, false, false);
        win.current = row;
        menu.row = row;
        menu.popup();
    }

    focus: true
    Keys.onPressed: (k) => {
        const n = fileModel.rowCount();
        if (!n) return;
        const cols = browser.viewMode === "grid" ? Math.max(1, Math.floor(grid.width / grid.cellWidth)) : 1;
        let c = win.current < 0 ? -1 : win.current;
        if (k.key === Qt.Key_Right && browser.viewMode === "grid") c = Math.min(n - 1, c + 1);
        else if (k.key === Qt.Key_Left && browser.viewMode === "grid") c = Math.max(0, c - 1);
        else if (k.key === Qt.Key_Down) c = Math.min(n - 1, c + cols);
        else if (k.key === Qt.Key_Up) c = Math.max(0, c - cols);
        else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter) { if (c >= 0) browser.activate(c); k.accepted = true; return }
        else if (k.key === Qt.Key_Home) c = 0;
        else if (k.key === Qt.Key_End) c = n - 1;
        else return;
        k.accepted = true;
        win.current = c;
        browser.select(c, false, k.modifiers & Qt.ShiftModifier);
        (browser.viewMode === "grid" ? grid : list).positionViewAtIndex(c, ListView.Contain);
    }

    // empty-area clicks clear the selection / open the background menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => { root.forceActiveFocus(); if (m.button === Qt.RightButton) root.contextMenu(-1, m.x, m.y); else { browser.select(-1, false, false); win.current = -1 } }
    }
    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: (d) => { browser.dropFiles(d.urls.join("\n"), browser.path); d.accept() }
    }

    Label {
        anchors.centerIn: parent
        visible: fileModel.rowCount() === 0 && !browser.busy
        text: browser.searching ? "Keine Treffer" : browser.inTrash ? "Der Papierkorb ist leer" : "Dieser Ordner ist leer"
        secondary: true; font.pixelSize: Theme.fontLarge
    }

    GridView {
        id: grid
        visible: browser.viewMode === "grid"
        anchors.fill: parent; anchors.margins: 10
        cellWidth: 112; cellHeight: 118
        model: fileModel
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        C.ScrollBar.vertical: C.ScrollBar {}
        delegate: Item {
            id: cell
            required property int index
            required property string name
            required property string path
            required property string iconName
            required property bool isImage
            required property bool selected
            width: grid.cellWidth; height: grid.cellHeight
            Drag.active: dragArea.drag.active
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
            Drag.mimeData: { "text/uri-list": "file://" + encodeURI(cell.path) }
            Rectangle {
                anchors.fill: parent; anchors.margins: 3; radius: Theme.radius
                color: cell.selected ? Theme.selection : dragArea.containsMouse ? Theme.hover : "transparent"
            }
            Item {
                id: iconBox
                anchors.horizontalCenter: parent.horizontalCenter; y: 8
                width: 64; height: 64
                Image { anchors.fill: parent; source: "image://icon/" + cell.iconName; sourceSize: Qt.size(64, 64); visible: !thumb.visible }
                Image {
                    id: thumb
                    anchors.fill: parent
                    visible: cell.isImage && status === Image.Ready
                    source: cell.isImage ? "file://" + encodeURI(cell.path) : ""
                    sourceSize: Qt.size(128, 128)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
            }
            Label {
                visible: root.renaming !== cell.index
                anchors.top: iconBox.bottom; anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 12
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideMiddle
                text: cell.name
                font.pixelSize: Theme.fontSmall + 1
            }
            RenameField { visible: root.renaming === cell.index; row: cell.index; current: cell.name
                anchors.top: iconBox.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width - 6 }
            MouseArea {
                id: dragArea
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                drag.target: dragProxy
                onPressed: (m) => { if (m.button === Qt.LeftButton && !cell.selected) root.click(cell.index, m) }
                onClicked: (m) => m.button === Qt.RightButton ? root.contextMenu(cell.index, m.x, m.y) : root.click(cell.index, m)
                onDoubleClicked: browser.activate(cell.index)
            }
            Item { id: dragProxy }
        }
    }

    ListView {
        id: list
        visible: browser.viewMode === "list"
        anchors.fill: parent
        model: fileModel
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        C.ScrollBar.vertical: C.ScrollBar {}
        headerPositioning: ListView.OverlayHeader
        header: Rectangle {
            width: list.width; height: 30; color: Theme.window; z: 2
            Row {
                x: 16; anchors.verticalCenter: parent.verticalCenter
                Label { width: list.width * 0.5; text: "Name"; secondary: true; font.pixelSize: Theme.fontSmall; font.weight: Font.DemiBold }
                Label { width: list.width * 0.13; text: "Größe"; secondary: true; font.pixelSize: Theme.fontSmall; font.weight: Font.DemiBold }
                Label { width: list.width * 0.2; text: "Geändert"; secondary: true; font.pixelSize: Theme.fontSmall; font.weight: Font.DemiBold }
                Label { width: list.width * 0.15; text: "Art"; secondary: true; font.pixelSize: Theme.fontSmall; font.weight: Font.DemiBold }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
        }
        delegate: Rectangle {
            id: rowItem
            required property int index
            required property string name
            required property string path
            required property string iconName
            required property string sizeText
            required property string modified
            required property string kindText
            required property bool selected
            width: list.width; height: 30
            color: selected ? Theme.selection : rm.containsMouse ? Theme.hover : (index % 2 ? Theme.raised : "transparent")
            Drag.active: rm.drag.active
            Drag.dragType: Drag.Automatic
            Drag.mimeData: { "text/uri-list": "file://" + encodeURI(rowItem.path) }
            Row {
                x: 16; anchors.verticalCenter: parent.verticalCenter
                Row {
                    width: list.width * 0.5; spacing: 8
                    Image { width: 20; height: 20; source: "image://icon/" + rowItem.iconName; sourceSize: Qt.size(20, 20) }
                    Label { visible: root.renaming !== rowItem.index; width: parent.width - 40; text: rowItem.name }
                    RenameField { visible: root.renaming === rowItem.index; row: rowItem.index; current: rowItem.name; width: parent.width - 40 }
                }
                Label { width: list.width * 0.13; text: rowItem.sizeText; secondary: true }
                Label { width: list.width * 0.2; text: rowItem.modified; secondary: true }
                Label { width: list.width * 0.15; text: rowItem.kindText; secondary: true }
            }
            MouseArea {
                id: rm
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                drag.target: proxy
                onPressed: (m) => { if (m.button === Qt.LeftButton && !rowItem.selected) root.click(rowItem.index, m) }
                onClicked: (m) => m.button === Qt.RightButton ? root.contextMenu(rowItem.index, m.x, m.y) : root.click(rowItem.index, m)
                onDoubleClicked: browser.activate(rowItem.index)
            }
            Item { id: proxy }
        }
    }

    ContextMenu { id: menu }
}
