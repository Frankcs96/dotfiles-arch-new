import QtQuick
import Quickshell
import Quickshell.Io

// Overall CPU load, sampled from /proc/stat (same technique as `top`: percent
// busy since the last sample, not an instantaneous snapshot).
Rectangle {
    id: root

    property real percent: 0
    property var _prevIdle: undefined
    property var _prevTotal: undefined

    readonly property color valueColor: percent >= 90 ? Theme.red
        : percent >= 70 ? Theme.yellow
        : Theme.fg

    // Reserve room for the widest possible reading ("100%") so the widget
    // never resizes -- and shoves its neighbours -- as the digit count
    // changes. The icon+number stay tight and flush to the right edge; any
    // slack from a narrower reading lands on the left, where there's no
    // adjacent widget for it to visually separate from.
    implicitWidth: iconText.implicitWidth + content.spacing + percentMetrics.advanceWidth + 27
    implicitHeight: 37
    radius: Theme.radius
    color: hover.hovered ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    Row {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 13.5
        spacing: 11

        Text {
            id: iconText
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.hasGlyphs ? "\uf2db" : "CPU"
            font.family: Theme.monoFont
            font.pixelSize: Theme.hasGlyphs ? 22 : 17
            font.bold: !Theme.hasGlyphs
            color: Theme.accent
        }

        Text {
            id: percentText
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.percent) + "%"
            font.family: Theme.monoFont
            font.pixelSize: 20
            color: root.valueColor
        }
    }

    TextMetrics {
        id: percentMetrics
        font: percentText.font
        text: "100%"
    }

    Process {
        id: proc
        command: ["cat", "/proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                // First line: "cpu  user nice system idle iowait irq softirq ..."
                const fields = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
                const idle = fields[3] + (fields[4] || 0);
                const total = fields.reduce((a, b) => a + b, 0);

                if (root._prevTotal !== undefined) {
                    const totalDelta = total - root._prevTotal;
                    const idleDelta = idle - root._prevIdle;
                    if (totalDelta > 0) root.percent = 100 * (1 - idleDelta / totalDelta);
                }
                root._prevIdle = idle;
                root._prevTotal = total;
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }

    // btop is a TUI, so it needs a terminal to live in -- exec'd bare it exits
    // immediately with nowhere to draw.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["ghostty", "-e", "btop"])
    }
}
