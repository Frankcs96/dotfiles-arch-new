import QtQuick

// hyprlock's input-field: 300x46, 1px outline, centred dots. The outline goes
// accent while PAM checks the password and red when it fails.
Rectangle {
    id: field

    readonly property bool failing: Auth.failText !== ""
    readonly property int dotSize: Math.round(height * 0.22)  // dots_size
    readonly property int dotGap: Math.round(dotSize * 0.35)  // dots_spacing
    readonly property int maxDots: Math.floor((width - 32 + dotGap) / (dotSize + dotGap))

    width: 300
    height: 46
    radius: Theme.radius
    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.8)
    border.width: 1
    border.color: failing ? Theme.red : Auth.busy ? Theme.accent : Theme.accentDim
    Behavior on border.color { ColorAnimation { duration: 200 } }

    // placeholder, or why the last attempt failed
    Text {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, field.width - 32)
        visible: Auth.buffer.length === 0
        text: field.failing ? Auth.failText : Auth.prompt
        color: field.failing ? Theme.red : Theme.fgDim
        font.family: Theme.monoFont
        font.pixelSize: 13
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
    }

    // typed text, only when PAM asks for something visible
    Text {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, field.width - 32)
        visible: Auth.echo && Auth.buffer.length > 0
        text: Auth.buffer
        color: Theme.fg
        font.family: Theme.monoFont
        font.pixelSize: 13
        elide: Text.ElideLeft
    }

    Row {
        anchors.centerIn: parent
        visible: !Auth.echo
        spacing: field.dotGap

        Repeater {
            // Fixed pool so earlier dots are not rebuilt (and re-faded) per key.
            model: field.maxDots

            delegate: Rectangle {
                required property int index
                readonly property bool on: index < Auth.buffer.length

                visible: on
                opacity: on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                width: field.dotSize
                height: width
                radius: width / 2
                color: Theme.fg
            }
        }
    }
}
