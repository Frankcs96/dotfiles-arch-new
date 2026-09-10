import QtQuick

// One selectable row in AudioPanel's device lists: icon, label, and a small
// accent dot when it is the active default.
Item {
    id: root

    required property string label
    required property string iconName
    property bool active: false
    signal clicked()

    width: parent ? parent.width : 0
    height: 38

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 8
        color: hover.hovered ? Theme.surface : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    HoverHandler { id: hover }

    ThemedIcon {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        iconName: root.iconName
        color: root.active ? Theme.accent : Theme.fgDim
    }

    Text {
        anchors.left: icon.right
        anchors.leftMargin: 10
        anchors.right: dot.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: 13
        font.bold: root.active
        color: root.active ? Theme.fg : Theme.fgDim
    }

    Rectangle {
        id: dot
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        radius: 3
        color: Theme.accent
        visible: root.active
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
