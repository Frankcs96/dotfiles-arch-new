import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Popup stack in the top-right corner of the focused monitor, lined up with
// the window gaps.
PanelWindow {
    id: root

    readonly property var shown: Notifications.popups.slice(0, Notifications.maxVisible)

    visible: shown.length > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "quickshell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors { top: true; right: true }
    margins { top: Theme.gap; right: Theme.gap }
    exclusiveZone: 0
    implicitWidth: 400
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"

    Column {
        id: stack
        width: parent.width
        spacing: 10

        Repeater {
            model: ScriptModel { values: root.shown }

            delegate: NotificationCard {
                required property var modelData
                notification: modelData
                width: stack.width
            }
        }
    }
}
