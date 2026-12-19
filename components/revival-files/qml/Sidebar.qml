import QtQuick
import QtQuick.Layouts
import Revival

Rectangle {
    color: Theme.sidebar
    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 20
        clip: true
        Column {
            id: col
            x: 10; y: 14; width: parent.width - 20
            spacing: 2
            Label { text: "Favoriten"; secondary: true; font.pixelSize: Theme.fontSmall; font.weight: Font.DemiBold; leftPadding: 8; bottomPadding: 4 }
            Repeater { model: browser.places; delegate: PlaceItem { required property var modelData; place: modelData } }
            Label { visible: browser.volumes.length > 0; text: "Geräte"; secondary: true; font.pixelSize: Theme.fontSmall
                font.weight: Font.DemiBold; leftPadding: 8; topPadding: 14; bottomPadding: 4 }
            Repeater { model: browser.volumes; delegate: PlaceItem { required property var modelData; place: modelData } }
        }
    }
}
