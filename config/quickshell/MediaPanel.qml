pragma Singleton

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris

PanelWindow {
    id: root

    visible: false

    WlrLayershell.namespace: "quickshell:media-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // e.g. `qs ipc call media toggle` / `qs ipc call media playPause` for keybinds.
    IpcHandler {
        target: "media"
        function toggle(): void    { root.toggle(); }
        function open(): void      { root.reveal(); }
        function close(): void     { root.dismiss(); }
        function playPause(): void { root.player?.togglePlaying(); }
        function next(): void      { root.player?.next(); }
        function previous(): void  { root.player?.previous(); }
    }

    anchors { top: true; left: true }
    // Opens centred under the bar pill (see revealAt), kept on screen.
    property real anchorX: implicitWidth / 2 + 8
    margins {
        top: 6
        left: Math.max(8, Math.min(anchorX - implicitWidth / 2,
                                   (screen?.width ?? 0) - implicitWidth - 8))
    }
    exclusiveZone: 0
    implicitWidth: 420
    implicitHeight: card.height
    color: "transparent"

    // ---- which player the bar and panel follow ----
    // Browsers keep their MPRIS player registered after the last tab with media
    // closes -- stopped, with no title -- so only players with a track count.
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle !== "")
    property MprisPlayer chosen: null

    // A player picked in the panel sticks while it is playing or nothing else
    // is; otherwise whatever is actually making sound wins.
    readonly property MprisPlayer player: {
        const ps = root.players;
        const playing = ps.find(p => p.isPlaying) ?? null;
        if (root.chosen && ps.indexOf(root.chosen) !== -1
            && (root.chosen.isPlaying || !playing))
            return root.chosen;
        return playing ?? ps[0] ?? null;
    }

    readonly property bool playing: player?.isPlaying ?? false

    readonly property bool hasLength: (player?.lengthSupported ?? false) && (player?.length ?? 0) > 0

    function fmt(secs) {
        if (!isFinite(secs) || secs < 0) secs = 0;
        const s = Math.floor(secs);
        const h = Math.floor(s / 3600);
        const m = Math.floor(s / 60) % 60;
        const ss = String(s % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss;
    }

    function playerName(p) {
        return p?.identity || p?.desktopEntry || "Player";
    }

    // MPRIS never pushes position updates; it has to be polled. Runs whenever
    // something plays, since the bar pill shows progress too.
    Timer {
        interval: 1000
        repeat: true
        running: root.playing
        onTriggered: root.player.positionChanged()
    }

    property real grabClearedAt: 0

    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: {
            root.grabClearedAt = Date.now();
            root.dismiss();
        }
    }

    // `x` is the pill's centre in screen coordinates.
    function toggleAt(x) {
        root.anchorX = x;
        root.toggle();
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
        root.player?.positionChanged();
        root.visible = true;
        grab.active = true;
        keys.forceActiveFocus();
    }

    function dismiss() {
        grab.active = false;
        root.visible = false;
    }

    ClippingRectangle {
        id: card
        width: parent.width
        height: body.implicitHeight
        radius: 16
        color: Theme.bg

        Item {
            id: keys
            focus: true
            Keys.onEscapePressed: root.dismiss()
            Keys.onSpacePressed: root.player?.togglePlaying()
            Keys.onLeftPressed: root.player?.previous()
            Keys.onRightPressed: root.player?.next()
        }

        MouseArea { anchors.fill: parent }

        // ---- backdrop: the cover, blurred into a wash of its own colours ----
        Image {
            id: backdropSrc
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            sourceSize: Qt.size(128, 128)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            anchors.margins: -40
            source: backdropSrc
            visible: backdropSrc.status === Image.Ready
            blurEnabled: true
            blur: 1
            blurMax: 64
            saturation: 0.5
            brightness: -0.05
            opacity: 0.9
        }

        // Fades the wash out toward the controls so text stays legible.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.15) }
                GradientStop { position: 0.6; color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.75) }
                GradientStop { position: 1.0; color: Theme.bg }
            }
        }

        Column {
            id: body
            width: parent.width
            topPadding: 20
            bottomPadding: 18
            spacing: 18

            // ---- nothing playing ----
            Text {
                visible: !root.player
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 10
                bottomPadding: 10
                text: "Nothing is playing"
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.fgFaint
            }

            // ---- cover + track ----
            Item {
                visible: !!root.player
                x: 20
                width: parent.width - 40
                height: 128

                Item {
                    id: coverBox
                    width: 128
                    height: 128

                    // Soft shadow lifting the cover off the wash.
                    RectangularShadow {
                        anchors.fill: cover
                        radius: cover.radius
                        blur: 24
                        offset: Qt.vector2d(0, 6)
                        color: Qt.rgba(0, 0, 0, 0.6)
                    }

                    ClippingRectangle {
                        id: cover
                        anchors.fill: parent
                        radius: 12
                        color: Theme.surface

                        Text {
                            anchors.centerIn: parent
                            visible: art.status !== Image.Ready
                            text: Theme.hasGlyphs ? "" : "♪"
                            font.family: Theme.monoFont
                            font.pixelSize: 40
                            color: Theme.overlay
                        }

                        Image {
                            id: art
                            anchors.fill: parent
                            source: root.player?.trackArtUrl ?? ""
                            sourceSize: Qt.size(256, 256)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: cover.radius
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.08)
                    }
                }

                Column {
                    anchors.left: coverBox.right
                    anchors.leftMargin: 18
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Row {
                        spacing: 8

                        Equalizer {
                            anchors.verticalCenter: parent.verticalCenter
                            playing: root.playing
                            color: root.playing ? Theme.accent : Theme.fgFaint
                            maxHeight: 11
                            barWidth: 2
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.playing ? "Now playing" : "Paused"
                            font.family: Theme.font
                            font.pixelSize: 10
                            font.bold: true
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 1.8
                            color: root.playing ? Theme.accent : Theme.fgFaint
                        }
                    }

                    Text {
                        width: parent.width
                        text: root.player?.trackTitle ?? ""
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        lineHeight: 1.05
                        font.family: Theme.font
                        font.pixelSize: 18
                        font.bold: true
                        color: Theme.fg
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: root.player?.trackArtist ?? ""
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 14
                        color: Theme.fgDim
                    }

                    Text {
                        width: parent.width
                        text: [root.player?.trackAlbum, root.playerName(root.player)]
                            .filter(s => s).join("  ·  ")
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: Theme.fgFaint
                    }
                }
            }

            // ---- progress ----
            Item {
                id: progress
                visible: !!root.player && root.hasLength
                x: 20
                width: parent.width - 40
                height: 30

                // While dragging, show where the thumb is rather than the
                // player's position, and seek once on release.
                property real dragValue: -1
                readonly property real value: dragValue >= 0 ? dragValue
                    : root.hasLength ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
                readonly property bool active: seekArea.containsMouse || seekArea.pressed

                Rectangle {
                    id: track
                    anchors.top: parent.top
                    anchors.topMargin: 5
                    width: parent.width
                    height: progress.active ? 6 : 4
                    radius: height / 2
                    color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.5)

                    Behavior on height { NumberAnimation { duration: 120 } }

                    Rectangle {
                        width: Math.max(height, track.width * progress.value)
                        height: parent.height
                        radius: parent.radius
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.accentDim }
                            GradientStop { position: 1; color: Theme.accent }
                        }
                    }

                    Rectangle {
                        x: track.width * progress.value - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14
                        height: 14
                        radius: 7
                        color: Theme.fg
                        opacity: progress.active ? 1 : 0
                        scale: progress.active ? 1 : 0.5

                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 120 } }
                    }
                }

                MouseArea {
                    id: seekArea
                    anchors.fill: track
                    anchors.topMargin: -8
                    anchors.bottomMargin: -8
                    hoverEnabled: true
                    enabled: root.player?.canSeek ?? false
                    cursorShape: Qt.PointingHandCursor

                    function valueAt(x) { return Math.max(0, Math.min(1, x / width)); }

                    onPressed: mouse => progress.dragValue = valueAt(mouse.x)
                    onPositionChanged: mouse => { if (pressed) progress.dragValue = valueAt(mouse.x); }
                    onReleased: {
                        root.player.position = progress.dragValue * root.player.length;
                        progress.dragValue = -1;
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    text: root.fmt(progress.value * (root.player?.length ?? 0))
                    font.family: Theme.monoFont
                    font.pixelSize: 11
                    color: Theme.fgDim
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: "-" + root.fmt((1 - progress.value) * (root.player?.length ?? 0))
                    font.family: Theme.monoFont
                    font.pixelSize: 11
                    color: Theme.fgFaint
                }
            }

            // ---- controls ----
            Row {
                visible: !!root.player
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22

                component CtrlButton: Rectangle {
                    id: btn
                    property string glyph
                    property string fallback
                    property bool on: false
                    property bool can: true
                    signal clicked

                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 20
                    color: btnHover.hovered && can ? Theme.surface : "transparent"
                    opacity: can ? 1 : 0.3

                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: btnHover }

                    Text {
                        anchors.centerIn: parent
                        text: Theme.hasGlyphs ? btn.glyph : btn.fallback
                        font.family: Theme.monoFont
                        font.pixelSize: 16
                        color: btn.on ? Theme.accent : btnHover.hovered ? Theme.fg : Theme.fgDim
                    }

                    TapHandler { enabled: btn.can; onTapped: btn.clicked() }
                }

                CtrlButton {
                    visible: root.player?.shuffleSupported ?? false
                    glyph: ""; fallback: "S"
                    on: root.player?.shuffle ?? false
                    onClicked: root.player.shuffle = !root.player.shuffle
                }

                CtrlButton {
                    glyph: ""; fallback: "|<"
                    can: root.player?.canGoPrevious ?? false
                    onClicked: root.player.previous()
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 60
                    height: 60

                    RectangularShadow {
                        anchors.fill: playBtn
                        radius: playBtn.radius
                        blur: playHover.hovered ? 28 : 18
                        spread: -2
                        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, root.playing ? 0.55 : 0.3)

                        Behavior on blur { NumberAnimation { duration: 150 } }
                    }

                    Rectangle {
                        id: playBtn
                        anchors.centerIn: parent
                        width: 58
                        height: 58
                        radius: 29
                        color: playHover.hovered ? Qt.lighter(Theme.accent, 1.12) : Theme.accent
                        scale: playTap.pressed ? 0.92 : 1
                        opacity: (root.player?.canTogglePlaying ?? false) ? 1 : 0.4

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        HoverHandler { id: playHover }

                        Text {
                            anchors.centerIn: parent
                            // The play triangle's ink sits left of its box; nudge it
                            // so it reads centred in the circle.
                            anchors.horizontalCenterOffset: root.playing ? 0 : 2
                            text: Theme.hasGlyphs ? (root.playing ? "" : "")
                                : (root.playing ? "||" : ">")
                            font.family: Theme.monoFont
                            font.pixelSize: 22
                            color: Theme.bg
                        }

                        TapHandler {
                            id: playTap
                            enabled: root.player?.canTogglePlaying ?? false
                            onTapped: root.player.togglePlaying()
                        }
                    }
                }

                CtrlButton {
                    glyph: ""; fallback: ">|"
                    can: root.player?.canGoNext ?? false
                    onClicked: root.player.next()
                }

                CtrlButton {
                    visible: root.player?.loopSupported ?? false
                    glyph: ""; fallback: "R"
                    on: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                    onClicked: {
                        const s = root.player.loopState;
                        root.player.loopState = s === MprisLoopState.None ? MprisLoopState.Playlist
                            : s === MprisLoopState.Playlist ? MprisLoopState.Track
                            : MprisLoopState.None;
                    }
                }
            }

            // ---- player switcher, only when there is a choice ----
            Column {
                visible: root.players.length > 1
                width: parent.width
                spacing: 2

                Divider {}
                SectionLabel { text: "Players" }

                Repeater {
                    model: root.players

                    delegate: Rectangle {
                        id: row
                        required property MprisPlayer modelData

                        x: 8
                        width: parent.width - 16
                        height: 34
                        radius: 8
                        color: rowHover.hovered ? Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.8) : "transparent"

                        HoverHandler { id: rowHover }

                        Rectangle {
                            id: dot
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7
                            height: 7
                            radius: 3.5
                            color: row.modelData === root.player ? Theme.accent : Theme.overlay
                        }

                        Text {
                            anchors.left: dot.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: root.playerName(row.modelData)
                                + (row.modelData.trackTitle ? "  ·  " + row.modelData.trackTitle : "")
                            font.family: Theme.font
                            font.pixelSize: 12
                            color: row.modelData === root.player ? Theme.fg : Theme.fgDim
                        }

                        TapHandler { onTapped: root.chosen = row.modelData }
                    }
                }
            }
        }

        // Hairline edge, drawn last so the backdrop never covers it.
        Rectangle {
            anchors.fill: parent
            radius: card.radius
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.55)
        }
    }
}
