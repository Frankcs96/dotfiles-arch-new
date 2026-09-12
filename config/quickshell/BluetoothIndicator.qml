import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bar button: click opens blueman-manager, middle-click powers the adapter.
// Hidden entirely when the machine has no Bluetooth controller, the same way
// WifiIndicator hides itself without Wi-Fi hardware.
Rectangle {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled

    // Only devices with a live link. `paired` is a much longer list -- every
    // keyboard and speaker the machine has ever met -- and says nothing about
    // whether anything is playing right now.
    readonly property int connectedCount: {
        if (!root.on || !Bluetooth.devices) return 0;
        return Bluetooth.devices.values.filter(d => d.connected).length;
    }

    visible: adapter !== null
    implicitWidth: icon.implicitWidth + 21
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    // md-bluetooth / _off / _connect. Written literally because \\u escapes
    // only reach the BMP and these sit above it.
    Text {
        id: icon
        anchors.centerIn: parent
        text: {
            if (!Theme.hasGlyphs) return root.on ? "BT" : "BT-";
            if (!root.on) return "󰂲";
            return root.connectedCount > 0 ? "󰂱" : "󰂯";
        }
        font.family: Theme.monoFont
        // Sized so the ink matches the other bar glyphs: md-bluetooth* fills 0.832 of
        // the em box, and 15 x that is ~12.5px of drawn mark, the height every
        // icon in the bar is normalised to. One shared pixelSize cannot do it --
        // the glyphs occupy different fractions of their box.
        font.pixelSize: Theme.hasGlyphs ? 25 : 17
        font.bold: !Theme.hasGlyphs
        // fg for a live link, matching WifiIndicator -- accent here shouted
        // over every other mark in the bar.
        color: !root.on ? Theme.fgFaint
            : root.connectedCount > 0 ? Theme.fg
            : Theme.fgDim

        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                // BlueZ's Powered, which is what blueman's own toggle writes.
                // It does not survive a reboot -- only an rfkill soft block
                // does, and that needs privileges this process does not have.
                if (root.adapter) root.adapter.enabled = !root.adapter.enabled;
            } else {
                Quickshell.execDetached(["blueman-manager"]);
            }
        }
    }
}
