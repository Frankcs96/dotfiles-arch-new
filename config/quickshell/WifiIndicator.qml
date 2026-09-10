import QtQuick
import Quickshell.Networking

// Bar button: click opens WifiPanel. Hidden entirely when there is no Wi-Fi
// hardware at all.
Rectangle {
    id: root

    readonly property WifiDevice device: {
        for (const d of Networking.devices.values)
            if (d.type === DeviceType.Wifi) return d;
        return null;
    }

    readonly property WifiNetwork active: {
        if (!device) return null;
        for (const n of device.networks.values)
            if (n.connected) return n;
        return null;
    }

    readonly property bool on: Networking.wifiEnabled && Networking.wifiHardwareEnabled
    readonly property bool connecting: root.on && !root.active
        && device && device.state === ConnectionState.Connecting

    readonly property int level: {
        if (!root.active) return 0;
        const s = root.active.signalStrength;
        if (s >= 80) return 3;
        if (s >= 55) return 2;
        if (s >= 30) return 1;
        return 0;
    }

    visible: device !== null
    implicitWidth: icon.implicitWidth + 12
    implicitHeight: 22
    radius: Theme.radius
    color: hover.hovered || WifiPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    // No active connection: the icon-theme's own disconnected glyph renders
    // fine and is a distinct enough shape (a slashed wedge) from our
    // hand-drawn signal glyph that swapping to it here is not jarring.
    ThemedIcon {
        id: fallbackIcon
        anchors.centerIn: parent
        visible: !root.on || (!root.active && !root.connecting)
        iconName: "network-wireless-disconnected-symbolic"
        color: root.on ? Theme.fgDim : Theme.overlay
        size: 15
    }

    WifiGlyph {
        id: icon
        anchors.centerIn: parent
        visible: !fallbackIcon.visible
        level: root.level
        connected: root.active !== null
        connecting: root.connecting
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: WifiPanel.toggle()
    }
}
