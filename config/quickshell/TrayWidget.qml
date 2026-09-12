import QtQuick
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
            // SNI hands over a *tray* icon, which apps deliberately ship
            // monochrome on Linux -- obs-tray is a Papirus panel glyph, and
            // Discord sends a plain white Clyde as a pixmap. Windows shows the
            // application's real icon instead, so look that up in the theme
            // first and keep the tray icon only for apps the theme has never
            // heard of.
            //
            // The id is the handle: "obs" and "spotify-client" are icon names
            // already, while "discord_status_icon_1" needs its suffix cut.
            readonly property string appIcon: {
                const id = String(item.modelData.id ?? "");
                const title = String(item.modelData.title ?? "").toLowerCase();
                for (const name of [id, id.split(/[_-]/)[0], title]) {
                    if (name !== "" && Quickshell.hasThemeIcon(name))
                        return Quickshell.iconPath(name);
                }
                return "";
            }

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
                source: item.appIcon !== "" ? item.appIcon : item.modelData.icon
                sourceSize: Qt.size(31, 31)
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            // Drawn in the app's own colours. The rest of the bar is
            // monochrome, so these are the one deliberate exception -- an app
            // icon is recognised by its colour as much as its shape, and a
            // flattened Discord blurple or Steam green is just a grey blob.
            // The pill still lights on hover, so there is feedback without
            // recolouring the mark.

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
