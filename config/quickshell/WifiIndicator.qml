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

    visible: device !== null
    implicitWidth: icon.implicitWidth + 21
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered || WifiPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    // WifiGlyph draws the unassociated state itself now, so there is no swap
    // to an icon-theme glyph and nothing here depends on which icon theme is
    // installed. A radio that is off reads fainter than one merely searching.
    WifiGlyph {
        id: icon
        anchors.centerIn: parent
        strength: root.active ? root.active.signalStrength : 0
        connected: root.active !== null
        connecting: root.connecting
        offColor: root.on ? Theme.fgDim : Theme.fgFaint
        activeColor: Theme.accent
        dimColor: Theme.accentDim
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: WifiPanel.toggle()
    }
}
