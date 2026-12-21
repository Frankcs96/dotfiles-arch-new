import QtQuick
import Quickshell

Rectangle {
    id: root

    implicitWidth: content.implicitWidth + 27
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered || CalendarPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 13

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd d MMM")
            font.family: Theme.font
            font.pixelSize: 20
            color: Theme.fgDim
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Theme.font
            font.pixelSize: 22
            font.bold: true
            color: Theme.fg
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: CalendarPanel.toggle()
    }
}
