import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    readonly property HyprlandMonitor hlMonitor: Hyprland.monitorFor(bar.screen)

    WlrLayershell.namespace: "quickshell:bar"

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        color: Theme.bg

        // subtle bottom hairline
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.surface
        }

        // ---- LEFT ----
        RowLayout {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Workspaces {
                monitorName: bar.hlMonitor?.name ?? ""
            }

            ActiveWindow {
                focusedHere: bar.hlMonitor?.focused ?? false
                Layout.maximumWidth: 420
            }
        }

        // ---- CENTER ----
        ClockWidget {
            anchors.centerIn: parent
        }

        // ---- RIGHT ----
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            TrayWidget {}
            VolumeWidget {}
        }
    }
}
