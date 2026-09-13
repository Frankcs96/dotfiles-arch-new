pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The session's notification daemon (org.freedesktop.Notifications). Only one
// process can own that name, so dunst must not be installed alongside it.
Singleton {
    id: root

    // Newest first. Every notification that arrives is shown as a popup until
    // it expires or is closed; nothing is kept afterwards.
    property var popups: []

    readonly property int maxVisible: 5

    // e.g. `qs ipc call notifications dismissAll` for a keybind.
    IpcHandler {
        target: "notifications"
        function dismissAll(): void { root.dismissAll(); }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            root.popups = [n].concat(root.popups.filter(p => p !== n));
            n.closed.connect(() => root.forget(n));
        }
    }

    function forget(n) {
        root.popups = root.popups.filter(p => p !== n);
    }

    function dismiss(n) {
        root.forget(n);
        n.dismiss();
    }

    function expire(n) {
        root.forget(n);
        n.expire();
    }

    function dismissAll() {
        const all = root.popups;
        root.popups = [];
        for (const n of all) n.dismiss();
    }

    // Survive a config reload without dropping what is on screen.
    Component.onCompleted: {
        root.popups = server.trackedNotifications.values.slice().reverse();
        for (const n of root.popups) n.closed.connect(() => root.forget(n));
    }
}
