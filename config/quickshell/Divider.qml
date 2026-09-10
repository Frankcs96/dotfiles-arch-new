import QtQuick

// Thin horizontal rule with breathing room, used between panel sections.
Item {
    width: parent ? parent.width : 0
    height: 13

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: 1
        color: Theme.surface
    }
}
