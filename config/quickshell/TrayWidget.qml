import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

RowLayout {
    spacing: 2

    Repeater {
        model: SystemTray.items

        delegate: Rectangle {
            id: item

            required property SystemTrayItem modelData

            // Same 22px pill the CPU, Wi-Fi and volume buttons use, so the
            // tray gets the same hover affordance instead of being bare icons.
            implicitWidth: 22
            implicitHeight: 22
            radius: Theme.radius
            color: hover.hovered ? Theme.surface : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }

            HoverHandler { id: hover }

            Image {
                id: icon
                anchors.centerIn: parent
                width: 20
                height: 20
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

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) item.modelData.secondaryActivate();
                    else item.modelData.activate();
                }
            }
        }
    }
}
