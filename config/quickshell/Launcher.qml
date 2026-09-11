import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Hyprland

PanelWindow {
    id: root

    property bool isOpen: false
    property string query: ""
    property int selected: 0

    readonly property int rowHeight: 56
    readonly property int maxRows: 7
    readonly property int panelWidth: 720

    visible: isOpen

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive
                                        : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"

    // ---------------------------------------------------------------- IPC --
    IpcHandler {
        target: "launcher"

        function toggle(): void { root.isOpen ? root.dismiss() : root.reveal(); }
        function open(): void   { root.reveal(); }
        function close(): void  { root.dismiss(); }

        // Open with the query pre-filled, e.g. `qs ipc call launcher search term`
        function search(term: string): void {
            root.reveal();
            input.text = term;
        }
    }

    function reveal(): void {
        // Put the launcher on whichever monitor currently has focus.
        const mon = Hyprland.focusedMonitor;
        if (mon) {
            const match = Quickshell.screens.find(s => s.name === mon.name);
            if (match) root.screen = match;
        }
        input.text = "";
        root.query = "";
        root.selected = 0;
        root.isOpen = true;
        input.forceActiveFocus();
    }

    function dismiss(): void {
        root.isOpen = false;
        input.text = "";
        root.query = "";
        root.selected = 0;
    }

    function launch(entry): void {
        if (!entry) return;
        root.dismiss();
        entry.execute();
    }

    // ------------------------------------------------------------ MATCHING --
    // Ordered tiers: exact > prefix > word-start > substring > metadata >
    // fuzzy subsequence. Higher tier always beats lower, so "fir" puts
    // Firefox above "Archive Manager" even though both contain the letters.
    function scoreEntry(entry, q) {
        const name    = (entry.name || "").toLowerCase();
        const generic = (entry.genericName || "").toLowerCase();
        const comment = (entry.comment || "").toLowerCase();
        const keys    = String(entry.keywords || "").toLowerCase();
        const exec    = (entry.execString || "").toLowerCase();

        if (name === q) return 10000;
        if (name.startsWith(q)) return 9000 - name.length;

        // start of any word in the name ("code" -> "Visual Studio Code")
        const words = name.split(/[\s\-_.]+/);
        for (const w of words)
            if (w.startsWith(q)) return 8000 - name.length;

        if (name.includes(q))    return 7000 - name.length;
        if (generic.includes(q)) return 6000;
        if (keys.includes(q))    return 5000;
        if (exec.includes(q))    return 4000;
        if (comment.includes(q)) return 3000;

        // subsequence: "gimp" -> "GNU Image Manipulation Program"
        if (root.isSubsequence(name, q)) return 2000 - name.length;

        return 0;
    }

    function isSubsequence(text, q) {
        let ti = 0;
        for (let qi = 0; qi < q.length; qi++) {
            while (ti < text.length && text[ti] !== q[qi]) ti++;
            if (ti >= text.length) return false;
            ti++;
        }
        return true;
    }

    readonly property var results: {
        const apps = DesktopEntries.applications.values
            .filter(a => a && !a.noDisplay && a.name);

        const q = root.query.trim().toLowerCase();

        if (q === "")
            return apps.slice().sort((a, b) => a.name.localeCompare(b.name));

        const scored = [];
        for (const a of apps) {
            const s = root.scoreEntry(a, q);
            if (s > 0) scored.push({ e: a, s: s });
        }
        scored.sort((x, y) => y.s - x.s || x.e.name.localeCompare(y.e.name));
        return scored.map(x => x.e);
    }

    onResultsChanged: root.selected = 0

    // --------------------------------------------------------------- SCRIM --
    Rectangle {
        anchors.fill: parent
        color: "#00000000"

        Rectangle {
            anchors.fill: parent
            color: Theme.bgAlt
            opacity: root.isOpen ? 0.6 : 0
            Behavior on opacity { NumberAnimation { duration: 130 } }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.dismiss()
        }
    }

    // --------------------------------------------------------------- PANEL --
    Rectangle {
        id: panel

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.18)

        width: root.panelWidth
        height: header.height + listArea.height + footer.height
        radius: 16
        color: Theme.bg
        border.width: 1
        border.color: Theme.surface

        opacity: root.isOpen ? 1 : 0
        scale: root.isOpen ? 1 : 0.96

        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on height  { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

        // swallow clicks so the scrim doesn't close the launcher
        MouseArea { anchors.fill: parent }

        // ---- search header ----
        Item {
            id: header
            width: parent.width
            height: 62

            // Nerd Font magnifier, falling back to a drawn one when the
            // patched font is not installed.
            Item {
                id: glass
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 20
                width: 16; height: 16

                Text {
                    anchors.centerIn: parent
                    visible: Theme.hasGlyphs
                    text: "\uf002"
                    font.family: Theme.monoFont
                    font.pixelSize: 14
                    color: Theme.fgFaint
                }

                Item {
                    anchors.fill: parent
                    visible: !Theme.hasGlyphs

                    Rectangle {
                        width: 11; height: 11; radius: 6
                        color: "transparent"
                        border.width: 1.8
                        border.color: Theme.fgFaint
                    }
                    Rectangle {
                        x: 10; y: 10
                        width: 6; height: 1.8
                        radius: 1
                        color: Theme.fgFaint
                        rotation: 45
                        transformOrigin: Item.Left
                    }
                }
            }

            TextInput {
                id: input
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: glass.right
                anchors.leftMargin: 12
                anchors.right: countLabel.left
                anchors.rightMargin: 12

                onTextChanged: root.query = text

                font.family: Theme.font
                font.pixelSize: 16
                color: Theme.fg
                selectionColor: Theme.accent
                selectedTextColor: Theme.bg
                clip: true
                focus: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search applications…"
                    font: parent.font
                    color: Theme.fgFaint
                    visible: parent.text.length === 0
                }

                Keys.onEscapePressed: root.dismiss()

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Down
                        || (event.key === Qt.Key_J && event.modifiers & Qt.ControlModifier)
                        || (event.key === Qt.Key_N && event.modifiers & Qt.ControlModifier)) {
                        if (root.results.length > 0)
                            root.selected = (root.selected + 1) % root.results.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up
                        || (event.key === Qt.Key_K && event.modifiers & Qt.ControlModifier)
                        || (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier)) {
                        if (root.results.length > 0)
                            root.selected = (root.selected - 1 + root.results.length) % root.results.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.launch(root.results[root.selected]);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        event.accepted = true;
                    }
                }
            }

            Text {
                id: countLabel
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 20
                text: root.results.length
                font.family: Theme.monoFont
                font.pixelSize: 11
                color: Theme.fgFaint
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.surface
            }
        }

        // ---- results ----
        Item {
            id: listArea
            anchors.top: header.bottom
            width: parent.width
            height: Math.min(root.results.length, root.maxRows) * root.rowHeight
                    + (root.results.length > 0 ? 8 : 0)

            ListView {
                id: list
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                clip: true

                model: root.results
                currentIndex: root.selected

                highlightMoveDuration: 120
                highlightMoveVelocity: -1
                preferredHighlightBegin: root.rowHeight
                preferredHighlightEnd: height - root.rowHeight
                highlightRangeMode: ListView.ApplyRange

                delegate: Item {
                    required property var modelData
                    required property int index

                    width: list.width
                    height: root.rowHeight

                    readonly property bool active: index === root.selected

                    // "" when the icon theme cannot resolve it -> letter tile
                    readonly property string iconSource:
                        modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        radius: 10
                        color: parent.active ? Theme.surface : "transparent"

                        Behavior on color { ColorAnimation { duration: 100 } }

                        // accent bar on the selected row
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            width: 3
                            height: parent.parent.active ? 26 : 0
                            radius: 2
                            color: Theme.accent
                            Behavior on height {
                                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Item {
                        id: appIcon
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 22
                        width: 34
                        height: 34

                        readonly property bool loaded: iconSource !== ""

                        IconImage {
                            anchors.fill: parent
                            implicitSize: 34
                            asynchronous: true
                            visible: appIcon.loaded
                            source: iconSource
                        }

                        // Not every app ships an icon our theme can resolve.
                        // Fall back to a letter tile instead of a broken image.
                        Rectangle {
                            anchors.fill: parent
                            visible: !appIcon.loaded
                            radius: 9
                            color: Theme.surface

                            Text {
                                anchors.centerIn: parent
                                text: (modelData.name || "?").charAt(0).toUpperCase()
                                font.family: Theme.font
                                font.pixelSize: 16
                                font.bold: true
                                color: Theme.accent
                            }
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: appIcon.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.rightMargin: 22
                        spacing: 2

                        Text {
                            width: parent.width
                            text: modelData.name
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.bold: active
                            color: active ? Theme.fg : Theme.fgDim
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: modelData.comment || modelData.genericName || ""
                            visible: text.length > 0
                            font.family: Theme.font
                            font.pixelSize: 11
                            color: Theme.fgFaint
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // onPositionChanged, not onEntered: a delegate created
                        // under a resting cursor must not steal the selection
                        // from the keyboard on open.
                        onPositionChanged: root.selected = index
                        onClicked: root.launch(modelData)
                    }
                }
            }

            // empty state
            Text {
                anchors.centerIn: parent
                visible: root.results.length === 0
                text: "No matches"
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.fgFaint
            }
        }

        // ---- footer hints ----
        Item {
            id: footer
            anchors.top: listArea.bottom
            width: parent.width
            height: 34

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Theme.surface
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 20
                text: "↑↓ navigate    ⏎ launch    esc close"
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.fgFaint
            }
        }
    }

    // keep the empty-state panel from collapsing awkwardly
    onIsOpenChanged: if (isOpen) input.forceActiveFocus()
}
