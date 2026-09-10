import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// A freedesktop icon-theme icon (breeze-dark's "-symbolic" set, inherited by
// Papirus-Dark), recoloured to any Theme colour regardless of the source
// icon's own fill.
Item {
    id: root

    required property string iconName
    property color color: Theme.fgDim
    property real size: 15

    implicitWidth: size
    implicitHeight: size

    IconImage {
        id: icon
        anchors.fill: parent
        implicitSize: root.size
        source: root.iconName ? Quickshell.iconPath(root.iconName, true) : ""
        visible: false
    }

    MultiEffect {
        anchors.fill: icon
        source: icon
        colorization: 1
        colorizationColor: root.color
        Behavior on colorizationColor { ColorAnimation { duration: 120 } }
    }
}
