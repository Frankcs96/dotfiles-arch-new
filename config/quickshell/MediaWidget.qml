import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris

// Now-playing pill. Hidden when no MPRIS player has a track, which also drops
// it out of the bar's RowLayout so it leaves no gap.
Rectangle {
    id: root

    readonly property MprisPlayer player: MediaPanel.player
    readonly property bool playing: player?.isPlaying ?? false
    readonly property real progress: player && player.length > 0
        ? Math.max(0, Math.min(1, player.position / player.length)) : 0

    visible: !!player
    implicitWidth: content.implicitWidth + 24
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered || MediaPanel.visible ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    Row {
        id: content
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        spacing: 10

        ClippingRectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            radius: 6
            color: Theme.surface2

            Image {
                id: thumb
                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(48, 48)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            Text {
                anchors.centerIn: parent
                visible: thumb.status !== Image.Ready
                text: Theme.hasGlyphs ? "" : "♪"
                font.family: Theme.monoFont
                font.pixelSize: 12
                color: Theme.fgFaint
            }
        }

        Equalizer {
            anchors.verticalCenter: parent.verticalCenter
            playing: root.playing
            color: root.playing ? Theme.accent : Theme.fgFaint
            maxHeight: 14
            barWidth: 2.5
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 360)
            elide: Text.ElideRight
            text: root.player?.trackTitle ?? ""
            font.family: Theme.font
            font.pixelSize: 18
            font.bold: true
            color: root.playing ? Theme.fg : Theme.fgDim
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            width: Math.min(implicitWidth, 200)
            elide: Text.ElideRight
            text: root.player?.trackArtist ?? ""
            font.family: Theme.font
            font.pixelSize: 16
            color: Theme.fgFaint
        }
    }

    // Hairline progress along the pill's bottom edge.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 2
        height: 2
        radius: 1
        color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.45)
        visible: (root.player?.lengthSupported ?? false) && (root.player?.length ?? 0) > 0

        Rectangle {
            width: parent.width * root.progress
            height: parent.height
            radius: parent.radius
            color: root.playing ? Theme.accent : Theme.fgFaint

            Behavior on width { NumberAnimation { duration: 900; easing.type: Easing.Linear } }
        }
    }

    // Click opens the panel; middle-click plays/pauses; scroll skips tracks.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) root.player?.togglePlaying();
            else MediaPanel.toggleAt(root.mapToGlobal(root.width / 2, 0).x);
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) root.player?.previous();
            else root.player?.next();
        }
    }
}
