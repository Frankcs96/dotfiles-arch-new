import QtQuick
import Quickshell

Row {
    spacing: 13

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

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
