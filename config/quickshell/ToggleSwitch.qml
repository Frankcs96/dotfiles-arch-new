import QtQuick

// Small hand-drawn on/off pill, used by the Wi-Fi and Bluetooth panels.
Item {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 34
    implicitHeight: 18

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.surface2
        border.width: root.checked ? 0 : 1
        border.color: Theme.overlay
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 2 : 2
        color: root.checked ? Theme.bgAlt : Theme.fgDim

        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
