import QtQuick
import Quickshell

Row {
    spacing: 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        font.family: Theme.font
        font.pixelSize: 15
        color: Theme.fgDim
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.family: Theme.font
        font.pixelSize: 17
        font.bold: true
        color: Theme.fg
    }
}
