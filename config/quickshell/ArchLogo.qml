import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

// Leftmost bar item. Click opens the launcher (same action as SUPER+Space).
Item {
    id: root

    implicitWidth: 70
    implicitHeight: 45

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: hover.hovered ? Theme.surface : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Image {
        id: mark
        anchors.centerIn: parent
        width: 30
        height: 30
        source: Qt.resolvedUrl("assets/arch-logo.svg")
        sourceSize: Qt.size(60, 60)
        fillMode: Image.PreserveAspectFit
        smooth: true
        visible: false
    }

    // Recolour the mark to the theme accent regardless of the source fill.
    MultiEffect {
        anchors.fill: mark
        source: mark
        colorization: 1
        colorizationColor: hover.hovered ? Theme.accent : Theme.fgDim
        Behavior on colorizationColor { ColorAnimation { duration: 120 } }
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"])
    }
}
