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

    // The theme's 58px bar was sized for a 2560x1440 desktop. Scale it down
    // with the screen's logical size so a 1080p laptop -- or any screen
    // running a compositor scale above 1 -- gets a proportional strip instead
    // of the full 58 logical pixels (which become 87 physical px at scale 1.5).
    // The cap keeps the 4K desktop exactly as it was; the floor keeps the bar
    // usable on very small or heavily scaled displays.
    readonly property real densityScale: Math.max(0.5, Math.min(1.0,
        Math.min(screen.width / 2560, screen.height / 1440)))
    readonly property int barHeight: Math.round(Theme.barHeight * densityScale)
    // Derive from the rounded height so the scaled content fills the panel
    // exactly rather than leaving a fractional pixel along the edge.
    readonly property real uiScale: barHeight / Theme.barHeight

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
        top: 0
        left: 0
        right: 0
    }

    implicitHeight: barHeight
    color: "transparent"

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.radius * bar.uiScale

        // Translucent so the layer blur (see the `blur-bar` rule in
        // hyprland.lua) frosts the wallpaper behind it, matching the
        // launcher and the quick panels.
        color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.85)

        // Hairline edge: what sells the glass, and the one place `overlay`
        // is still the right colour.
        border.width: 1
        border.color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.55)

        // All widgets are authored at the theme's 58px size and scaled
        // uniformly here, so every font, icon, pill and gap shrinks together.
        // The canvas is widened by the inverse so it still fills the screen.
        Item {
            id: canvas
            width: surface.width / bar.uiScale
            height: surface.height / bar.uiScale
            scale: bar.uiScale
            transformOrigin: Item.TopLeft

            // ---- LEFT ----
            RowLayout {
                id: leftRow
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                ArchLogo {}

                Workspaces {
                    monitorName: bar.hlMonitor?.name ?? ""
                }

            }

            // ---- MEDIA ----
            // Centred in the gap between the workspaces and the clock, mirroring
            // the tray on the other side.
            MediaWidget {
                anchors.verticalCenter: parent.verticalCenter
                x: {
                    const gapStart = leftRow.x + leftRow.width;
                    return gapStart + (clock.x - gapStart - width) / 2;
                }
            }

            // ---- CENTER ----
            ClockWidget {
                id: clock
                anchors.centerIn: parent
            }

            // ---- TRAY ----
            // Centred in the gap between the clock and the system row rather than
            // joined to either. Free-floating keeps app icons clear of the glyph
            // row they read badly against, without giving up the right half of the
            // bar where the hand looks for a tray. It is centred on the gap, so it
            // grows both ways into empty space and moves nothing when an app
            // starts or quits.
            TrayWidget {
                id: tray
                anchors.verticalCenter: parent.verticalCenter
                x: {
                    const gapStart = clock.x + clock.width;
                    return gapStart + (sysRow.x - gapStart - width) / 2;
                }
            }

            // ---- RIGHT ----
            RowLayout {
                id: sysRow
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                CpuWidget {}
                WifiIndicator {}
                BluetoothIndicator {}
                VolumeWidget {}
                BatteryIndicator {}
            }
        }
    }
}
