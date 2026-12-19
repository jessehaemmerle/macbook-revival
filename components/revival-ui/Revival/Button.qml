import QtQuick
import Revival

// Text button. `primary` uses the accent color.
Rectangle {
    id: b
    property string text
    property string icon: ""
    property bool primary: false
    property bool enabled_: true
    signal clicked()
    implicitHeight: 32
    implicitWidth: row.implicitWidth + 28
    radius: Theme.radius
    opacity: enabled_ ? 1 : 0.45
    color: primary ? (ma.pressed ? Qt.darker(Theme.accent, 1.1) : ma.containsMouse ? Theme.accentHover : Theme.accent)
                   : (ma.pressed ? Theme.pressed : ma.containsMouse ? Theme.hover : Theme.raised)
    border.color: primary ? "transparent" : Theme.border
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    activeFocusOnTab: true
    Keys.onReturnPressed: if (enabled_) clicked()
    Keys.onSpacePressed: if (enabled_) clicked()
    Rectangle { anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3; color: "transparent"
        border.color: Theme.accent; border.width: 2; visible: b.activeFocus }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Glyph { icon: b.icon; visible: b.icon !== ""; font.pixelSize: 15; color: b.primary ? Theme.accentText : Theme.text }
        Label { text: b.text; color: b.primary ? Theme.accentText : Theme.text; font.weight: Font.Medium }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: if (b.enabled_) b.clicked() }
}
