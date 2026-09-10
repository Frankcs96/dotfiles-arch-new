import QtQuick

// Small caption above a group of rows (AudioPanel's "Output device" etc).
Item {
    width: parent ? parent.width : 0
    height: 26

    property alias text: label.text

    Text {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        font.family: Theme.font
        font.pixelSize: 11
        color: Theme.overlay
    }
}
