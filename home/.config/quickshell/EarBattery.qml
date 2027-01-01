pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// Share the single RFCOMM connection across all monitors.
Singleton {
    id: root
    readonly property string address: {
        const pattern = /^(nothing\s+)?ear\s*\(?3\)?$/i;
        const device = Bluetooth.devices.values.find(d => d.connected &&
            (pattern.test(d.deviceName) || pattern.test(d.name)));
        return device?.address ?? "";
    }
    property var levels: []
    property string activeAddress: ""
    property bool refreshing: false

    function refresh() {
        levels = [];
        retry.stop();
        retry.interval = 800;
        refreshing = reader.running;
        if (reader.running) reader.running = false;
        else if (address) retry.restart();
    }

    onAddressChanged: refresh()
    Component.onCompleted: refresh()

    Timer {
        id: retry
        interval: 800
        onTriggered: {
            if (!root.address || reader.running) return;
            root.activeAddress = root.address;
            reader.command = ["python3", Quickshell.shellPath("ear_battery.py"), root.address];
            reader.running = true;
        }
    }

    Process {
        id: reader
        stdout: SplitParser {
            onRead: line => {
                if (root.activeAddress === root.address)
                    root.levels = JSON.parse(line);
            }
        }
        onExited: {
            root.levels = [];
            retry.interval = root.refreshing ? 800 : 15000;
            root.refreshing = false;
            if (root.address) retry.restart();
        }
    }
}
