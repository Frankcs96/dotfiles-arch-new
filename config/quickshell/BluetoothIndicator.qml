import QtQuick
import Quickshell.Bluetooth

// Bar button: click opens BluetoothPanel. Hidden entirely when there is no
// Bluetooth adapter at all.
Rectangle {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    readonly property bool anyConnected: {
        if (!adapter) return false;
        for (const d of adapter.devices.values)
            if (d.connected) return true;
        return false;
    }

    readonly property string iconName: !adapter || !adapter.enabled
        ? "network-bluetooth-inactive-symbolic"
        : (anyConnected ? "network-bluetooth-activated-symbolic" : "network-bluetooth-symbolic")

    readonly property color iconColor: !adapter || !adapter.enabled ? Theme.overlay
        : anyConnected ? Theme.accent
        : Theme.fgDim

    visible: adapter !== null
    implicitWidth: icon.implicitWidth + 12
    implicitHeight: 22
    radius: Theme.radius
    color: hover.hovered || BluetoothPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    ThemedIcon {
        id: icon
        anchors.centerIn: parent
        iconName: root.iconName
        color: root.iconColor
        size: 15
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: BluetoothPanel.toggle()
    }
}
