//@ pragma UseQApplication

import QtQuick
import Quickshell

ShellRoot {
    // Keep listening for docked case reports even before the audio panel opens.
    readonly property var earMonitor: EarBattery

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Bar {}
        }
    }

    // Single launcher instance, moved to the focused monitor when opened.
    Launcher {}

    // Notification popups, following the focused monitor.
    NotificationPopups {}
}
