//@ pragma UseQApplication

import QtQuick
import Quickshell

ShellRoot {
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
