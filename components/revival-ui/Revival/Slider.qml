import QtQuick
import Revival

// Thick slider with an icon inside the track (control-center style). value 0..1.
Item {
    id: sl
    property real value: 0.5
    property string icon: ""
    signal moved(real value)
    implicitHeight: 30; implicitWidth: 240
    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.raised
        border.color: Theme.border
        clip: true
        Rectangle {
            height: parent.height
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, sl.value)))
            radius: height / 2
            color: Theme.dark ? "#ECEEF4" : "#FFFFFF"
            border.color: Theme.border
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Theme.fast } }
        }
        Glyph { x: 9; anchors.verticalCenter: parent.verticalCenter; icon: sl.icon; color: "#3A3D48"; font.pixelSize: 16 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function set(mx) { const v = Math.max(0, Math.min(1, mx / width)); sl.value = v; sl.moved(v) }
        onPressed: (m) => set(m.x)
        onPositionChanged: (m) => { if (pressed) set(m.x) }
        onWheel: (w) => { const v = Math.max(0, Math.min(1, sl.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))); sl.value = v; sl.moved(v) }
    }
}
