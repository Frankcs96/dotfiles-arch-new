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

    // Signal is bucketed to 10% steps before sorting, so small fluctuations
    // during a scan don't keep reshuffling the list under the cursor.
    readonly property var networks: {
        if (!device) return [];
        return device.networks.values.slice().sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            const sa = Math.round(a.signalStrength * 10), sb = Math.round(b.signalStrength * 10);
            if (sa !== sb) return sb - sa;
            return a.name.localeCompare(b.name);
        });
    }

    readonly property bool wifiUsable: Networking.wifiHardwareEnabled && Networking.wifiEnabled

    // The network whose password is being typed. The entry lives outside the
    // ListView so rescans can never destroy it (and the text/focus with it).
    property WifiNetwork pending: null
    property string pendingError: ""
    property bool showPassword: false

    function isSecured(n) {
        return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe;
    }

    function percent(n) { return Math.round(n.signalStrength * 100) + "%"; }

    function askPassword(n) {
        root.pendingError = "";
        root.showPassword = false;
        pwInput.text = "";
        root.pending = n;
        Qt.callLater(() => pwInput.forceActiveFocus());
    }

    function cancelPassword() {
        root.pending = null;
        root.pendingError = "";
        pwInput.text = "";
    }

    function submitPassword() {
        if (!root.pending || pwInput.text.length === 0 || root.pending.stateChanging) return;
        root.pendingError = "";
        root.pending.connectWithPsk(pwInput.text);
    }

    // Any click outside the panel (the bar included) makes Hyprland clear the
    // grab, which closes it. When that click was on our own bar icon, its
    // toggle() lands right after; ignore it rather than instantly reopening.
    property real grabClearedAt: 0

    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: {
            root.grabClearedAt = Date.now();
            root.dismiss();
        }
    }

    function toggle() {
        if (root.visible) root.dismiss();
        else if (Date.now() - root.grabClearedAt > 300) root.reveal();
    }

    function reveal() {
        const mon = Hyprland.focusedMonitor;
        if (mon) {
            const match = Quickshell.screens.find(s => s.name === mon.name);
            if (match) root.screen = match;
        }
        if (device) device.scannerEnabled = true;
        root.visible = true;
        grab.active = true;
    }

    function dismiss() {
        grab.active = false;
        root.visible = false;
        root.cancelPassword();
        if (device) device.scannerEnabled = false;
    }

    Connections {
        target: root.pending
        function onConnectionFailed(reason) {
            root.pendingError = ConnectionFailReason.toString(reason);
            pwInput.selectAll();
            pwInput.forceActiveFocus();
        }
        function onConnectedChanged() {
            if (root.pending && root.pending.connected) root.cancelPassword();
        }
    }

    component PanelButton: Rectangle {
        id: btn
        property string label
        property bool primary: false
        signal clicked()

        implicitWidth: btnText.implicitWidth + 28
        implicitHeight: 30
        radius: 7
        opacity: enabled ? 1 : 0.4
        color: primary
            ? (btnArea.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
            : (btnArea.containsMouse ? Theme.surface2 : Theme.surface)
        Behavior on color { ColorAnimation { duration: 100 } }

        Text {
            id: btnText
            anchors.centerIn: parent
            text: btn.label
            font.family: Theme.font
            font.pixelSize: 12
            font.bold: btn.primary
            color: btn.primary ? Theme.bg : Theme.fg
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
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
                visible: root.device && Networking.wifiEnabled && !root.pending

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
            height: root.pending ? pwView.height
                : (root.wifiUsable && root.networks.length > 0) ? Math.min(list.contentHeight, 340) + 8
                : 64

            Text {
                anchors.centerIn: parent
                visible: !Networking.wifiHardwareEnabled
                text: "Wi-Fi is disabled in hardware (check a physical switch)"
                width: parent.width - 40
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.fgFaint
            }

            Text {
                anchors.centerIn: parent
                visible: Networking.wifiHardwareEnabled && !Networking.wifiEnabled
                text: "Wi-Fi is off"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.fgFaint
            }

            Text {
                anchors.centerIn: parent
                visible: root.wifiUsable && root.networks.length === 0 && !root.pending
                text: "Scanning…"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.fgFaint
            }

            ListView {
                id: list
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                clip: true
                visible: root.wifiUsable && !root.pending
                boundsBehavior: Flickable.StopAtBounds

                // ScriptModel diffs each new array against the last one, so
                // rows are moved rather than destroyed and rebuilt on every scan.
                model: ScriptModel { values: root.networks }

                move: Transition { NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }
                displaced: Transition { NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }

                delegate: Item {
                    id: row
                    required property WifiNetwork modelData

                    property string errorText: ""

                    readonly property bool needsPassword:
                        root.isSecured(modelData) && !modelData.known && !modelData.connected

                    readonly property string status: {
                        if (row.errorText) return row.errorText;
                        if (modelData.stateChanging)
                            return modelData.state === ConnectionState.Disconnecting ? "Disconnecting…" : "Connecting…";
                        if (modelData.connected) return "Connected";
                        if (modelData.known) return "Saved";
                        return "";
                    }

                    width: list.width
                    height: 46

                    Connections {
                        target: row.modelData
                        function onConnectionFailed(reason) {
                            if (root.pending !== row.modelData)
                                row.errorText = ConnectionFailReason.toString(reason);
                        }
                        function onConnectedChanged() {
                            if (row.modelData.connected) row.errorText = "";
                        }
                    }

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
                        strength: row.modelData.signalStrength
                        activeColor: row.modelData.connected ? Theme.accent : Theme.fg
                        connecting: row.modelData.stateChanging
                    }

                    Column {
                        anchors.left: sigIcon.right
                        anchors.leftMargin: 11
                        anchors.right: lockIcon.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.bold: row.modelData.connected
                            color: row.modelData.connected ? Theme.fg : Theme.fgDim
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: row.status
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 10
                            color: row.errorText ? Theme.red
                                : row.modelData.connected ? Theme.accentDim
                                : Theme.fgFaint
                        }
                    }

                    ThemedIcon {
                        id: lockIcon
                        anchors.right: pct.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        size: 12
                        visible: root.isSecured(row.modelData)
                        iconName: "object-locked-symbolic"
                        color: Theme.fgFaint
                    }

                    Text {
                        id: pct
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        horizontalAlignment: Text.AlignRight
                        text: root.percent(row.modelData)
                        font.family: Theme.monoFont
                        font.pixelSize: 11
                        color: row.modelData.connected ? Theme.fgDim : Theme.fgFaint
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        enabled: !row.modelData.stateChanging
                        onClicked: {
                            row.errorText = "";
                            if (row.modelData.connected) {
                                row.modelData.disconnect();
                            } else if (row.needsPassword) {
                                root.askPassword(row.modelData);
                            } else {
                                row.modelData.connect();
                            }
                        }
                    }
                }
            }

            // ---- password entry for an unknown secured network ----
            Column {
                id: pwView
                width: parent.width
                visible: root.pending !== null
                topPadding: 10
                bottomPadding: 14
                spacing: 10

                Item {
                    width: parent.width
                    height: 36

                    Rectangle {
                        id: backBtn
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 7
                        color: backHover.hovered ? Theme.surface : "transparent"

                        ThemedIcon {
                            anchors.centerIn: parent
                            iconName: "go-previous-symbolic"
                            size: 14
                            color: backHover.hovered ? Theme.fg : Theme.fgDim
                        }

                        HoverHandler { id: backHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.cancelPassword() }
                    }

                    WifiGlyph {
                        id: pwGlyph
                        anchors.left: backBtn.right
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        strength: root.pending ? root.pending.signalStrength : 0
                        connecting: root.pending ? root.pending.stateChanging : false
                    }

                    Column {
                        anchors.left: pwGlyph.right
                        anchors.leftMargin: 11
                        anchors.right: pwPct.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: root.pending ? root.pending.name : ""
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.bold: true
                            color: Theme.fg
                        }

                        Text {
                            width: parent.width
                            text: root.pending && root.pending.stateChanging ? "Connecting…" : "Enter the network password"
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 10
                            color: Theme.fgFaint
                        }
                    }

                    Text {
                        id: pwPct
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.pending ? root.percent(root.pending) : ""
                        font.family: Theme.monoFont
                        font.pixelSize: 11
                        color: Theme.fgFaint
                    }
                }

                Rectangle {
                    x: 14
                    width: parent.width - 28
                    height: 36
                    radius: 8
                    color: Theme.surface
                    border.width: 1
                    border.color: root.pendingError ? Theme.red
                        : pwInput.activeFocus ? Theme.accentDim
                        : Theme.surface2
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    TextInput {
                        id: pwInput
                        anchors.left: parent.left
                        anchors.right: eyeBtn.left
                        anchors.leftMargin: 12
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.fg
                        selectionColor: Theme.accentDim
                        selectedTextColor: Theme.bg
                        readOnly: root.pending ? root.pending.stateChanging : false
                        clip: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Password"
                            font: parent.font
                            color: Theme.fgFaint
                            visible: parent.text.length === 0
                        }

                        onTextEdited: root.pendingError = ""
                        Keys.onReturnPressed: root.submitPassword()
                        Keys.onEnterPressed: root.submitPassword()
                        Keys.onEscapePressed: root.cancelPassword()
                    }

                    Rectangle {
                        id: eyeBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 6
                        color: eyeHover.hovered ? Theme.surface2 : "transparent"

                        ThemedIcon {
                            anchors.centerIn: parent
                            iconName: root.showPassword ? "view-hidden-symbolic" : "view-visible-symbolic"
                            size: 14
                            color: eyeHover.hovered ? Theme.fg : Theme.fgDim
                        }

                        HoverHandler { id: eyeHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                root.showPassword = !root.showPassword;
                                pwInput.forceActiveFocus();
                            }
                        }
                    }
                }

                Text {
                    x: 14
                    width: parent.width - 28
                    visible: root.pendingError.length > 0
                    text: root.pendingError
                    wrapMode: Text.WordWrap
                    font.family: Theme.font
                    font.pixelSize: 11
                    color: Theme.red
                }

                Item {
                    width: parent.width
                    height: 30

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        spacing: 8

                        PanelButton {
                            label: "Cancel"
                            onClicked: root.cancelPassword()
                        }

                        PanelButton {
                            primary: true
                            label: root.pending && root.pending.stateChanging ? "Connecting…" : "Connect"
                            enabled: pwInput.text.length > 0 && !(root.pending && root.pending.stateChanging)
                            onClicked: root.submitPassword()
                        }
                    }
                }
            }
        }
    }
}
