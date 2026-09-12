import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

RowLayout {
    spacing: 4

    // An empty RowLayout child still costs the bar a spacing on each side, so
    // with nothing in the tray this left a 12px hole between Bluetooth and
    // volume where a 6px gap belongs. Hidden items are dropped from the
    // layout entirely, which collapses it.
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items

        delegate: Rectangle {
            id: item

            required property SystemTrayItem modelData

            // Same 22px pill the CPU, Wi-Fi and volume buttons use, so the
            // tray gets the same hover affordance instead of being bare icons.
            implicitWidth: 37
            implicitHeight: 37
            radius: Theme.radius
            color: hover.hovered ? Theme.surface : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }

            HoverHandler { id: hover }

            // 31, not the pill's full width: the bar normalises marks on drawn
            // ink, and an app icon fills more of its canvas than a font glyph
            // fills its em box. 31 puts a typical tray icon on the row's 21px
            // of ink. App art varies, so this is a calibration, not a constant
            // -- an icon with unusual padding will still sit a little off.
            //
            // sourceSize makes the provider hand back a texture already at the
            // size we draw. Without it Qt keeps the app's full-resolution icon
            // -- Discord ships 100x100 for a 34px slot -- and mipmap then
            // blends between the 50 and 25 levels, which is what made these
            // read softer than the font glyphs beside them.
            Image {
                id: icon
                anchors.centerIn: parent
                // The font glyphs either side of the tray land a pixel above
                // the pill's true centre -- ink is not centred in the em box --
                // so a geometrically centred bitmap reads low against them.
                // Match the row rather than the box.
                anchors.verticalCenterOffset: -1
                width: 31
                height: 31
                source: item.modelData.icon
                sourceSize: Qt.size(31, 31)
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: false
            }

            // Tray icons ship in whatever colours their app chose, which puts
            // full-colour marks next to an otherwise monochrome bar. Flatten
            // them to the theme the same way ArchLogo and ThemedIcon do:
            // fg at rest like every other mark, accent under the cursor.
            MultiEffect {
                anchors.fill: icon
                source: icon
                colorization: 1
                colorizationColor: hover.hovered ? Theme.accent : Theme.fg
                Behavior on colorizationColor { ColorAnimation { duration: 120 } }
            }

            // Most tray apps put their real interface behind the right-click
            // menu -- pausing a sync, picking a server, quitting. SNI exposes
            // it as a DBus menu object, which QsMenuAnchor can open against
            // this pill.
            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.item: item
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    // `onlyMenu` is the app saying it has no activate action at
                    // all, so a left click there must open the menu or the icon
                    // does nothing whatsoever.
                    if (mouse.button === Qt.RightButton || item.modelData.onlyMenu) {
                        if (item.modelData.hasMenu) menu.open();
                    } else if (mouse.button === Qt.MiddleButton) {
                        item.modelData.secondaryActivate();
                    } else {
                        item.modelData.activate();
                    }
                }
            }
        }
    }
}
