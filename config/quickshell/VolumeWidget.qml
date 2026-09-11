import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Rectangle {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round((sink?.audio?.volume ?? 0) * 100)

    // keeps the sink's audio properties bound/live
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    implicitWidth: content.implicitWidth + 16
    implicitHeight: 22
    radius: Theme.radius
    color: hover.hovered || AudioPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        // Speaker glyph tracking the level; the text captions are the
        // fallback for a machine without the patched font.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (!Theme.hasGlyphs) return root.muted ? "MUTE" : "VOL";
                if (root.muted) return "\uf026";
                return root.percent >= 50 ? "\uf028" : "\uf027";
            }
            font.family: Theme.monoFont
            font.pixelSize: Theme.hasGlyphs ? 15 : 10
            font.bold: !Theme.hasGlyphs
            color: root.muted ? Theme.red : Theme.fgFaint
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.percent + "%"
            font.family: Theme.monoFont
            font.pixelSize: 12
            color: root.muted ? Theme.red : Theme.fg
        }
    }

    // Click opens the device/volume panel; middle-click is the quick mute
    // toggle (same shortcut TrayWidget uses for an item's secondary action);
    // the scroll wheel adjusts volume right here, no need to open anything.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                if (root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted;
            } else {
                AudioPanel.toggle();
            }
        }

        onWheel: wheel => {
            if (!root.sink?.audio) return;
            const step = wheel.angleDelta.y > 0 ? 0.02 : -0.02;
            root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step));
        }
    }
}
