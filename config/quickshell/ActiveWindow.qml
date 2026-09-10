import QtQuick
import Quickshell
import Quickshell.Hyprland

Text {
    required property bool focusedHere

    text: focusedHere ? (Hyprland.activeToplevel?.title ?? "") : ""
    elide: Text.ElideRight
    font.family: Theme.font
    font.pixelSize: 12
    color: Theme.fgDim
    verticalAlignment: Text.AlignVCenter
}
