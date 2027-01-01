pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower

PanelWindow {
    id: root

    visible: false
    WlrLayershell.namespace: "quickshell:battery-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: true; right: true }
    margins { top: 6; right: 8 }
    exclusiveZone: 0
    implicitWidth: 320
    implicitHeight: body.height
    color: "transparent"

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
        if (visible) dismiss();
        else if (Date.now() - grabClearedAt > 300) reveal();
    }

    function reveal() {
        const monitor = Hyprland.focusedMonitor;
        const match = Quickshell.screens.find(s => s.name === monitor?.name);
        if (match) screen = match;
        failed = false;
        visible = true;
        grab.active = true;
        if (!write.running) refresh();
    }

    function dismiss() {
        grab.active = false;
        visible = false;
        preview = 0;
    }

    IpcHandler {
        target: "battery"
        function toggle(): void { root.toggle(); }
        function open(): void { root.reveal(); }
        function close(): void { root.dismiss(); }
    }

    readonly property var modes: ["power-saver", "balanced", "performance"]
    property string mode: ""
    property int limit: 0
    property int preview: 0
    property bool failed: false
    readonly property bool busy: readMode.running || readLimit.running || write.running || saveLimit.running
    property int requestedLimit: 0

    function refresh() {
        readMode.running = true;
        readLimit.running = true;
    }

    Process {
        id: readMode
        command: ["tlp-stat", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const profile = text.trim().split("/")[0];
                root.mode = root.modes.includes(profile) ? profile : "";
            }
        }
    }

    Process {
        id: readLimit
        command: ["cat", "/sys/class/power_supply/BAT0/charge_control_end_threshold"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.limit = Number(text.trim()) || 0;
                root.preview = 0;
                if (root.requestedLimit) {
                    if (root.limit === root.requestedLimit)
                        saveLimit.running = true;
                    else root.failed = true;
                    root.requestedLimit = 0;
                }
            }
        }
    }

    function apply(args, newLimit = 0) {
        if (busy) return;
        failed = false;
        requestedLimit = newLimit;
        write.command = ["sudo", "-n", "/usr/bin/tlp"].concat(args);
        write.running = true;
    }

    Process {
        id: write
        onExited: code => {
            root.failed = code !== 0;
            if (root.failed) root.requestedLimit = 0;
            root.refresh();
        }
    }

    // Save only after BAT0 reports the requested limit. The sudo rule
    // restricts this edit to one percentage in the dedicated TLP file.
    Process {
        id: saveLimit
        command: ["sudo", "-n", "/usr/bin/sed", "--sandbox", "-i",
                  "/STOP_CHARGE_THRESH_BAT0=/cSTOP_CHARGE_THRESH_BAT0=" + root.limit,
                  "/etc/tlp.d/99-quickshell.conf"]
        onExited: code => root.failed = code !== 0
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.bg
        border.color: Theme.surface

        Column {
            id: body
            width: parent.width
            topPadding: 12
            bottomPadding: 14
            focus: true
            Keys.onEscapePressed: root.dismiss()

            Item {
                width: parent.width - 28
                x: 14
                height: 24
                Text {
                    text: "Battery"
                    font { family: Theme.font; pixelSize: 14; bold: true }
                    color: Theme.fg
                }
                Text {
                    anchors.right: parent.right
                    text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
                    font { family: Theme.monoFont; pixelSize: 14 }
                    color: Theme.accent
                }
            }

            Divider {}
            SectionLabel { text: "Power mode" }
            Repeater {
                model: root.modes
                DeviceRow {
                    required property string modelData
                    required property int index
                    label: ["Power saver", "Balanced", "Performance"][index]
                    iconName: "power-profile-" + modelData + "-symbolic"
                    active: root.mode === modelData
                    enabled: !root.busy && root.mode !== ""
                    opacity: root.mode ? 1 : 0.5
                    onClicked: if (!active) root.apply([modelData])
                }
            }

            Divider {}
            Item {
                x: 14
                width: parent.width - 28
                height: 26
                Text {
                    text: "Maximum charge"
                    font { family: Theme.font; pixelSize: 13 }
                    color: Theme.fg
                }
                Text {
                    anchors.right: parent.right
                    text: root.limit ? (root.preview || root.limit) + "%" : "Unavailable"
                    font { family: Theme.monoFont; pixelSize: 13 }
                    color: root.limit ? Theme.accent : Theme.fgDim
                }
            }

            Slider {
                x: 14
                width: parent.width - 28
                visible: root.limit > 0
                enabled: !root.busy
                value: ((root.preview || root.limit) - 1) / 99
                onMoved: fraction => root.preview = 1 + Math.round(fraction * 99)
                onCanceled: root.preview = 0
                onReleased: {
                    if (root.preview && root.preview !== root.limit)
                        root.apply(["setcharge", "0", String(root.preview), "BAT0"], root.preview);
                    else root.preview = 0;
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width - width) * parent.value
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.accent
                }
            }

            Text {
                x: 14
                width: parent.width - 28
                topPadding: 8
                visible: root.failed || (!root.mode && !root.busy)
                text: root.failed ? "Change failed. Check TLP and sudo permissions."
                                  : "TLP power modes unavailable."
                wrapMode: Text.WordWrap
                font { family: Theme.font; pixelSize: 12 }
                color: Theme.yellow
            }
        }
    }
}
