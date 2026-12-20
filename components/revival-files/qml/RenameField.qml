import QtQuick
import Revival

// Inline rename: Enter confirms, Esc cancels. Pre-selects the name without extension.
TextField {
    id: f
    property int row: -1
    property string current: ""
    implicitHeight: 26
    onVisibleChanged: if (visible) {
        text = current;
        input.forceActiveFocus();
        const dot = current.lastIndexOf(".");
        input.select(0, dot > 0 ? dot : current.length);
    }
    onAccepted: { browser.rename(row, text); root.renaming = -1; root.forceActiveFocus() }
    input.Keys.onEscapePressed: { root.renaming = -1; root.forceActiveFocus() }
    input.onActiveFocusChanged: if (!input.activeFocus && visible) { browser.rename(row, text); root.renaming = -1 }
}
