import QtQuick
import Revival

// On/off switch.
Rectangle {
    id: s
    property bool checked: false
    signal toggled(bool checked)
    implicitWidth: 38; implicitHeight: 22
    radius: height / 2
    color: checked ? Theme.accent : (Theme.dark ? Qt.rgba(1,1,1,0.18) : Qt.rgba(0,0,0,0.18))
    Behavior on color { ColorAnimation { duration: Theme.normal } }
    Rectangle {
        width: 18; height: 18; radius: 9; y: 2
        x: s.checked ? s.width - width - 2 : 2
        color: "white"
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: { s.checked = !s.checked; s.toggled(s.checked) } }
}
