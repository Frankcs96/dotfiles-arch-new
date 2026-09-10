pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth

PanelWindow {
    id: root

    visible: false
    readonly property int panelWidth: 300

    WlrLayershell.namespace: "quickshell:bluetooth-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // e.g. `qs ipc call bluetooth toggle`, for a keybind or debugging.
    IpcHandler {
        target: "bluetooth"
        function toggle(): void { root.toggle(); }
        function open(): void   { root.reveal(); }
        function close(): void  { root.dismiss(); }
    }

    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 6; right: 8 }
    exclusiveZone: 0
    implicitWidth: panelWidth
    implicitHeight: content.height
    color: "transparent"

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    readonly property var devices: {
        if (!adapter) return [];
        return adapter.devices.values.slice().sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            return (a.name || "").localeCompare(b.name || "");
        });
    }

    function toggle() { root.visible ? root.dismiss() : root.reveal(); }

    function reveal() {
        const mon = Hyprland.focusedMonitor;
        if (mon) {
            const match = Quickshell.screens.find(s => s.name === mon.name);
            if (match) root.screen = match;
        }
        if (adapter && adapter.enabled) adapter.discovering = true;
        root.visible = true;
    }

    function dismiss() {
        root.visible = false;
        if (adapter) adapter.discovering = false;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    Rectangle {
        id: content
        width: parent.width
        height: header.height + body.height
        radius: 14
        color: Theme.bg
        border.width: 1
        border.color: Theme.surface

        MouseArea { anchors.fill: parent }

        Item {
            id: header
            width: parent.width
            height: 48

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth"
                font.family: Theme.font
                font.pixelSize: 14
                font.bold: true
                color: Theme.fg
            }

            Text {
                anchors.right: toggle.left
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                visible: root.adapter && root.adapter.enabled
                text: root.adapter && root.adapter.discovering ? "Scanning…" : ""
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.overlay
            }

            ToggleSwitch {
                id: toggle
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                checked: root.adapter ? root.adapter.enabled : false
                onToggled: c => { if (root.adapter) root.adapter.enabled = c; }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.surface
            }
        }

        Item {
            id: body
            anchors.top: header.bottom
            width: parent.width
            height: Math.min(list.contentHeight, 340) + 8

            Text {
                anchors.centerIn: parent
                visible: !root.adapter
                text: "No Bluetooth adapter found"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.overlay
            }

            Text {
                anchors.centerIn: parent
                visible: root.adapter && !root.adapter.enabled
                text: "Bluetooth is off"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.overlay
            }

            Text {
                anchors.centerIn: parent
                visible: root.adapter && root.adapter.enabled && root.devices.length === 0
                text: "No devices found"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.overlay
            }

            ListView {
                id: list
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                clip: true
                visible: root.adapter && root.adapter.enabled
                boundsBehavior: Flickable.StopAtBounds
                model: root.devices

                delegate: Item {
                    id: row
                    required property BluetoothDevice modelData
                    required property int index

                    width: list.width
                    height: 46

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 8
                        color: rowHover.hovered ? Theme.surface : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    HoverHandler { id: rowHover }

                    ThemedIcon {
                        id: devIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        size: 16
                        iconName: row.modelData.icon || "bluetooth-symbolic"
                        color: row.modelData.connected ? Theme.accent : Theme.fgDim
                    }

                    Text {
                        anchors.left: devIcon.right
                        anchors.leftMargin: 10
                        anchors.right: forgetBtn.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name || row.modelData.deviceName || row.modelData.address
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.bold: row.modelData.connected
                        color: row.modelData.connected ? Theme.fg : Theme.fgDim
                    }

                    ThemedIcon {
                        id: forgetBtn
                        anchors.right: trailing.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        size: 12
                        visible: row.modelData.paired
                        iconName: "list-remove-symbolic"
                        color: forgetHover.hovered ? Theme.red : Theme.overlay

                        HoverHandler { id: forgetHover }
                        TapHandler {
                            onTapped: row.modelData.forget()
                        }
                    }

                    Text {
                        id: trailing
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.pairing ? "Pairing…"
                            : row.modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                            : row.modelData.connected ? "Connected"
                            : row.modelData.paired ? "Paired" : ""
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: Theme.overlay
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: trailing.width + forgetBtn.width + 20
                        cursorShape: Qt.PointingHandCursor
                        enabled: !row.modelData.pairing
                            && row.modelData.state !== BluetoothDeviceState.Connecting
                        onClicked: {
                            if (row.modelData.connected) row.modelData.disconnect();
                            else if (row.modelData.paired) row.modelData.connect();
                            else row.modelData.pair();
                        }
                    }
                }
            }
        }
    }
}
