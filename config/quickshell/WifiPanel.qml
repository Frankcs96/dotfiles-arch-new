pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking

PanelWindow {
    id: root

    visible: false
    readonly property int panelWidth: 320

    WlrLayershell.namespace: "quickshell:wifi-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // e.g. `qs ipc call wifi toggle`, for a keybind or debugging.
    IpcHandler {
        target: "wifi"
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

    readonly property WifiDevice device: {
        for (const d of Networking.devices.values)
            if (d.type === DeviceType.Wifi) return d;
        return null;
    }

    readonly property var networks: {
        if (!device) return [];
        return device.networks.values.slice().sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
    }

    function toggle() { root.visible ? root.dismiss() : root.reveal(); }

    function reveal() {
        const mon = Hyprland.focusedMonitor;
        if (mon) {
            const match = Quickshell.screens.find(s => s.name === mon.name);
            if (match) root.screen = match;
        }
        if (device) device.scannerEnabled = true;
        root.visible = true;
    }

    function dismiss() {
        root.visible = false;
        if (device) device.scannerEnabled = false;
    }

    // click-outside-to-close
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

        MouseArea { anchors.fill: parent } // swallow clicks

        Item {
            id: header
            width: parent.width
            height: 48

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi"
                font.family: Theme.font
                font.pixelSize: 14
                font.bold: true
                color: Theme.fg
            }

            ThemedIcon {
                id: refreshBtn
                anchors.right: toggle.left
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                iconName: "view-refresh-symbolic"
                color: refreshHover.hovered ? Theme.fg : Theme.fgDim
                size: 15
                visible: root.device && Networking.wifiEnabled

                HoverHandler { id: refreshHover }
                TapHandler {
                    onTapped: root.device.scannerEnabled = true
                }
            }

            ToggleSwitch {
                id: toggle
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                checked: Networking.wifiEnabled
                onToggled: c => Networking.wifiEnabled = c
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
                visible: !Networking.wifiHardwareEnabled
                text: "Wi-Fi is disabled in hardware (check a physical switch)"
                width: parent.width - 40
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.overlay
            }

            Text {
                anchors.centerIn: parent
                visible: Networking.wifiHardwareEnabled && !Networking.wifiEnabled
                text: "Wi-Fi is off"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.overlay
            }

            Text {
                anchors.centerIn: parent
                visible: Networking.wifiHardwareEnabled && Networking.wifiEnabled && root.networks.length === 0
                text: "Scanning…"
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
                visible: Networking.wifiHardwareEnabled && Networking.wifiEnabled
                boundsBehavior: Flickable.StopAtBounds
                model: root.networks

                delegate: Column {
                    id: row
                    required property WifiNetwork modelData
                    required property int index

                    readonly property bool needsPassword:
                        modelData.security !== WifiSecurityType.Open
                        && modelData.security !== WifiSecurityType.Owe
                        && !modelData.known
                        && !modelData.connected

                    property bool expanded: false
                    property string errorText: ""

                    width: list.width

                    Connections {
                        target: row.modelData
                        function onConnectionFailed(reason) {
                            row.errorText = ConnectionFailReason.toString(reason);
                            row.expanded = row.needsPassword;
                        }
                        function onConnectedChanged() {
                            if (row.modelData.connected) { row.expanded = false; row.errorText = ""; }
                        }
                    }

                    Item {
                        id: mainRow
                        width: row.width
                        height: 46

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: 8
                            color: rowHover.hovered ? Theme.surface : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        HoverHandler { id: rowHover }

                        WifiGlyph {
                            id: sigIcon
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            level: {
                                const s = row.modelData.signalStrength;
                                if (s >= 80) return 3;
                                if (s >= 55) return 2;
                                if (s >= 30) return 1;
                                return 0;
                            }
                            connected: true
                            activeColor: row.modelData.connected ? Theme.accent : Theme.fgDim
                        }

                        Text {
                            anchors.left: sigIcon.right
                            anchors.leftMargin: 10
                            anchors.right: lockIcon.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.bold: row.modelData.connected
                            color: row.modelData.connected ? Theme.fg : Theme.fgDim
                        }

                        ThemedIcon {
                            id: lockIcon
                            anchors.right: trailing.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            size: 12
                            visible: row.modelData.security !== WifiSecurityType.Open
                                && row.modelData.security !== WifiSecurityType.Owe
                            iconName: "object-locked-symbolic"
                            color: Theme.overlay
                        }

                        Text {
                            id: trailing
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.stateChanging
                                ? (row.modelData.state === ConnectionState.Connecting ? "Connecting…" : "…")
                                : (row.modelData.connected ? "Connected" : "")
                            font.family: Theme.font
                            font.pixelSize: 11
                            color: Theme.overlay
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.rightMargin: trailing.width + 10
                            cursorShape: Qt.PointingHandCursor
                            enabled: !row.modelData.stateChanging
                            onClicked: {
                                row.errorText = "";
                                if (row.modelData.connected) {
                                    row.modelData.disconnect();
                                } else if (row.needsPassword) {
                                    row.expanded = !row.expanded;
                                } else {
                                    row.modelData.connect();
                                }
                            }
                        }
                    }

                    // password entry, shown for unknown secured networks
                    Item {
                        width: row.width
                        height: row.expanded ? 64 : 0
                        clip: true
                        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Column {
                            width: parent.width
                            spacing: 6
                            y: 4

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                height: 30
                                radius: 7
                                color: Theme.surface
                                border.width: pwInput.activeFocus ? 1 : 0
                                border.color: Theme.accent

                                TextInput {
                                    id: pwInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: Theme.fg
                                    selectionColor: Theme.accent
                                    clip: true

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Password"
                                        font: parent.font
                                        color: Theme.overlay
                                        visible: parent.text.length === 0
                                    }

                                    Keys.onReturnPressed: row.submit()
                                    Keys.onEnterPressed: row.submit()
                                    Keys.onEscapePressed: row.expanded = false
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                text: row.errorText
                                visible: row.errorText.length > 0
                                font.family: Theme.font
                                font.pixelSize: 11
                                color: Theme.red
                            }
                        }
                    }

                    function submit() {
                        if (pwInput.text.length === 0) return;
                        row.errorText = "";
                        row.modelData.connectWithPsk(pwInput.text);
                    }

                    onExpandedChanged: if (expanded) pwInput.forceActiveFocus()
                }
            }
        }
    }
}
