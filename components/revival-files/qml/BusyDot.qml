import QtQuick
import Revival

Rectangle {
    width: 8; height: 8; radius: 4; color: Theme.accent
    SequentialAnimation on opacity { running: visible; loops: Animation.Infinite
        NumberAnimation { to: 0.2; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
}
