pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire

PanelWindow {
    id: root

    visible: false
    readonly property int panelWidth: 320

    WlrLayershell.namespace: "quickshell:audio-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // e.g. `qs ipc call audio open|close|toggle`, for a keybind or debugging.
    IpcHandler {
        target: "audio"
        function toggle(): void { root.toggle(); }
        function open(): void   { root.reveal(); }
        function close(): void  { root.dismiss(); }
    }

    anchors { top: true; right: true }
    margins { top: 6; right: 8 }
    exclusiveZone: 0
    implicitWidth: panelWidth
    implicitHeight: content.height
    color: "transparent"

    function nodeLabel(n) {
        return n.description || n.nickname || n.name;
    }

    // Physical devices only: no per-app streams, no sink-monitor "sources",
    // none of Pipewire's internal driver/bridge nodes (Dummy-Driver,
    // Freewheel-Driver, Midi-Bridge, ALSA's raw pre-split hw node, ...).
    // A real device is Audio type-flagged AND actually a sink/source -- the
    // "AudioSink"/"AudioSource" flags don't mean what their names suggest
    // (confirmed against `pw-dump`'s media.class: real sinks here report
    // type Audio|Sink, not AudioSink).
    readonly property var sinks: {
        const out = [];
        for (const n of Pipewire.nodes.values) {
            if (n.isSink && (n.type & PwNodeType.Audio) && !(n.type & PwNodeType.Stream)) out.push(n);
        }
        out.sort((a, b) => root.nodeLabel(a).localeCompare(root.nodeLabel(b)));
        return out;
    }

    readonly property var sources: {
        const out = [];
        for (const n of Pipewire.nodes.values) {
            if (!n.isSink && (n.type & PwNodeType.Audio) && (n.type & PwNodeType.Source)
                && !(n.type & PwNodeType.Stream) && !n.name.endsWith(".monitor"))
                out.push(n);
        }
        out.sort((a, b) => root.nodeLabel(a).localeCompare(root.nodeLabel(b)));
        return out;
    }

    // Keep every listed node's audio properties live while the panel is open.
    PwObjectTracker { objects: root.sinks.concat(root.sources) }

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
        root.visible = true;
        grab.active = true;
    }

    function dismiss() {
        grab.active = false;
        root.visible = false;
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
            height: 40

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "Audio"
                font.family: Theme.font
                font.pixelSize: 14
                font.bold: true
                color: Theme.fg
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.surface
            }
        }

        Column {
            id: body
            anchors.top: header.bottom
            width: parent.width
            topPadding: 4
            bottomPadding: 8
            spacing: 2

            // ---- master output volume ----
            Item {
                id: outRow
                width: parent.width - 28
                x: 14
                height: 40

                readonly property PwNode sink: Pipewire.defaultAudioSink
                readonly property bool muted: sink?.audio?.muted ?? false

                ThemedIcon {
                    id: outIcon
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    size: 17
                    iconName: outRow.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                    color: outRow.muted ? Theme.red : Theme.fg

                    TapHandler {
                        onTapped: if (outRow.sink?.audio) outRow.sink.audio.muted = !outRow.sink.audio.muted
                    }
                }

                Slider {
                    anchors.left: outIcon.right
                    anchors.leftMargin: 12
                    anchors.right: outPct.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    value: outRow.sink?.audio?.volume ?? 0
                    onMoved: v => { if (outRow.sink?.audio) outRow.sink.audio.volume = v; }
                }

                Text {
                    id: outPct
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    horizontalAlignment: Text.AlignRight
                    text: Math.round((outRow.sink?.audio?.volume ?? 0) * 100) + "%"
                    font.family: Theme.monoFont
                    font.pixelSize: 11
                    color: Theme.fgFaint
                }
            }

            EarWidget {
                x: 14
                width: body.width - 28
            }

            SectionLabel { text: "Output device" }

            Repeater {
                model: root.sinks
                delegate: DeviceRow {
                    required property PwNode modelData
                    width: body.width
                    label: root.nodeLabel(modelData)
                    iconName: "audio-headphones-symbolic"
                    active: Pipewire.defaultAudioSink === modelData
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }

            Divider {}

            // ---- master input mute ----
            Item {
                id: inRow
                width: parent.width - 28
                x: 14
                height: 40

                readonly property PwNode source: Pipewire.defaultAudioSource
                readonly property bool muted: source?.audio?.muted ?? false

                ThemedIcon {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    size: 17
                    iconName: inRow.muted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"
                    color: inRow.muted ? Theme.red : Theme.fg
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 30
                    anchors.verticalCenter: parent.verticalCenter
                    text: inRow.muted ? "Microphone muted" : "Microphone"
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.fgDim
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (inRow.source?.audio) inRow.source.audio.muted = !inRow.source.audio.muted
                }
            }

            SectionLabel { text: "Input device" }

            Repeater {
                model: root.sources
                delegate: DeviceRow {
                    required property PwNode modelData
                    width: body.width
                    label: root.nodeLabel(modelData)
                    iconName: "audio-input-microphone-symbolic"
                    active: Pipewire.defaultAudioSource === modelData
                    onClicked: Pipewire.preferredDefaultAudioSource = modelData
                }
            }
        }
    }
}
