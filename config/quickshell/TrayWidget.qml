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

            Image {
                id: icon
                anchors.centerIn: parent
                width: 34
                height: 34
                source: item.modelData.icon
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                visible: false
            }

            // Tray icons ship in whatever colours their app chose, which puts
            // full-colour marks next to an otherwise monochrome bar. Flatten
            // them to the theme the same way ArchLogo and ThemedIcon do:
            // fgDim at rest, accent under the cursor.
            MultiEffect {
                anchors.fill: icon
                source: icon
                colorization: 1
                colorizationColor: hover.hovered ? Theme.accent : Theme.fgDim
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
