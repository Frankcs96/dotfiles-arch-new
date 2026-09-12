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

    // Float the bar off the screen edges by the same gap windows use, so it
    // reads as another tile in the layout rather than a chrome strip. The
    // exclusive zone follows the margin automatically, which leaves exactly
    // `gap` between the bar and the first window too.
    margins {
        top: 0,
        left: Theme.gap
        right: Theme.gap
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius

        // Translucent so the layer blur (see the `blur-bar` rule in
        // hyprland.lua) frosts the wallpaper behind it, matching the
        // launcher and the quick panels.
        color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.72)

        // Hairline edge: what sells the glass, and the one place `overlay`
        // is still the right colour.
        border.width: 1
        border.color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.55)

        // ---- LEFT ----
        RowLayout {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            ArchLogo {}

            Workspaces {
                monitorName: bar.hlMonitor?.name ?? ""
            }

        }

        // ---- CENTER ----
        ClockWidget {
            anchors.centerIn: parent
        }

        // ---- RIGHT ----
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // Tray first: this row is right-anchored and grows leftward, so
            // anything left of a widget shifts when that widget resizes while
            // anything right of it holds still. The tray is the only member
            // whose width changes on its own -- an app starting or quitting
            // moved the indicators 43px -- so it takes the end that grows into
            // empty bar. The rule then keeps app icons from reading as part of
            // the system row, which they lose against as bitmaps among glyphs.
            TrayWidget { id: tray }
            BarSeparator { visible: tray.visible }

            CpuWidget {}
            WifiIndicator {}
            BluetoothIndicator {}
            VolumeWidget {}
        }
    }
}
