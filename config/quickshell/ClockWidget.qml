import QtQuick
import Quickshell

Row {
    spacing: 16

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        font.family: Theme.font
        font.pixelSize: 24
        color: Theme.fgDim
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.family: Theme.font
        font.pixelSize: 27
        font.bold: true
        color: Theme.fg
    }
}
