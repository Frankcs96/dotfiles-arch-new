import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

Rectangle {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round((sink?.audio?.volume ?? 0) * 100)

    // The bar should say where the sound is going, not only how loud it is.
    //
    // Only the node is visible from here, never the card, so device.form_factor
    // and device.icon_name -- the properties that would answer this outright --
    // are out of reach. The name carries it for wired and USB outputs, whose
    // descriptions spell it out ("Scarlett 2i2 3rd Gen Headphones / Line 1-2").
    //
    // A Bluetooth sink names itself after the model instead, so "WH-CH720N"
    // matches no word however many properties are searched. BlueZ knows what
    // the thing is, though, so the sink's api.bluez5.address is matched back to
    // its device and that device's freedesktop icon ("audio-headset") answers.
    readonly property var headphoneWords: ["headphone", "headset", "earbud", "earphone", "airpod"]

    readonly property bool headphones: {
        const n = root.sink;
        if (!n) return false;

        const blob = [n.name, n.description, n.nickname].join(" ").toLowerCase();
        if (root.headphoneWords.some(w => blob.indexOf(w) !== -1)) return true;

        const addr = (n.properties ?? ({}))["api.bluez5.address"];
        if (!addr || !Bluetooth.devices) return false;
        const dev = Bluetooth.devices.values.find(
            d => (d.address ?? "").toLowerCase() === addr.toLowerCase());
        if (!dev) return false;
        const icon = (dev.icon ?? "").toLowerCase();
        return root.headphoneWords.some(w => icon.indexOf(w) !== -1);
    }

    // keeps the sink's audio properties bound/live
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    implicitWidth: content.implicitWidth + 27
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered || AudioPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 11

        // Speaker glyph tracking the level; the text captions are the
        // fallback for a machine without the patched font.
        //
        // Muted and silent-but-unmuted share the crossed-out speaker, since
        // both mean nothing is coming out; the red tint below is what tells
        // them apart. Headphones outrank the level -- which device is playing
        // matters more at a glance than how loud it is.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (!Theme.hasGlyphs) return root.muted ? "MUTE" : "VOL";
                if (root.headphones) return "󰋋";
                if (root.muted) return "\ueee8";
                if (root.percent >= 67) return "\uf028";
                if (root.percent >= 34) return "\uf027";
                if (root.percent > 0) return "\uf026";
                return "\ueee8";
            }
            font.family: Theme.monoFont
            // Sized so the ink matches the other bar glyphs: fa-volume_* fills 0.827 of
            // the em box, and 15 x that is ~12.4px of drawn mark, the height every
            // icon in the bar is normalised to. One shared pixelSize cannot do it --
            // the glyphs occupy different fractions of their box.
            font.pixelSize: Theme.hasGlyphs ? 25 : 17
            font.bold: !Theme.hasGlyphs
            color: root.muted ? Theme.red : Theme.accent
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.percent + "%"
            font.family: Theme.monoFont
            font.pixelSize: 20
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
