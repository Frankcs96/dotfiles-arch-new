import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

RowLayout {
    id: root

    required property string monitorName

    spacing: 4

    Repeater {
        model: ScriptModel {
            values: Hyprland.workspaces.values
                .filter(ws => ws.monitor?.name === root.monitorName)
                .sort((a, b) => a.id - b.id)
        }

        delegate: Rectangle {
            required property HyprlandWorkspace modelData

            readonly property bool isActive: modelData.focused

            implicitWidth: isActive ? 30 : 22
            implicitHeight: 22
            radius: height / 2

            color: isActive ? Theme.accent
                 : modelData.urgent ? Theme.red
                 : Theme.surface

            Behavior on implicitWidth {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: 140 }
            }

            Text {
                anchors.centerIn: parent
                text: modelData.name
                font.family: Theme.font
                font.pixelSize: 12
                font.bold: parent.isActive
                color: parent.isActive ? Theme.bgAlt : Theme.fgDim
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.activate()
            }
        }
    }
}
