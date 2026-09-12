import QtQuick

// Bouncing level bars while `playing`; they settle into a low static row when paused.
Row {
    id: root

    property bool playing: false
    property color color: Theme.accent
    property real barWidth: 3
    property real maxHeight: 14

    spacing: 2
    height: maxHeight

    Repeater {
        // Different periods per bar so they never sync up into one pulse.
        model: [470, 360, 540, 410]

        delegate: Rectangle {
            id: bar
            required property int modelData
            required property int index

            anchors.bottom: parent.bottom
            width: root.barWidth
            radius: width / 2
            color: root.color
            height: root.maxHeight * 0.3

            SequentialAnimation on height {
                running: root.playing
                loops: Animation.Infinite
                NumberAnimation {
                    to: root.maxHeight * [1, 0.7, 0.9, 0.6][bar.index]
                    duration: bar.modelData
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: root.maxHeight * [0.3, 0.45, 0.25, 0.35][bar.index]
                    duration: bar.modelData
                    easing.type: Easing.InOutSine
                }
                onRunningChanged: if (!running) bar.height = root.maxHeight * 0.3
            }
        }
    }
}
