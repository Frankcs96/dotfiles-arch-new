import QtQuick
import Quickshell

// Phosphor login screen: a greetd greeter that mirrors the hyprlock lock
// screen, so logging in and unlocking look the same. Installed to
// /etc/greetd/phosphor/quickshell by setup-greeter.sh, which also drops in
// Theme.qml (from apply.sh) and a generated Config.qml next to these files.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Component {
            GreeterWindow {}
        }
    }
}
