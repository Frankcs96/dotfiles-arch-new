pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

PanelWindow {
    id: root

    visible: false

    WlrLayershell.namespace: "quickshell:calendar-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // e.g. `qs ipc call calendar toggle`, for a keybind or debugging.
    IpcHandler {
        target: "calendar"
        function toggle(): void { root.toggle(); }
        function open(): void   { root.reveal(); }
        function close(): void  { root.dismiss(); }
    }

    // Anchored to the top edge only, so the layer shell centres it under the clock.
    anchors { top: true }
    margins { top: 6 }
    exclusiveZone: 0
    implicitWidth: 340
    implicitHeight: content.height
    color: "transparent"

    SystemClock {
        id: clock
        precision: root.visible ? SystemClock.Seconds : SystemClock.Hours
    }

    // Month on display, as the 1st of that month. Reset to today on every open.
    property date shown: new Date()
    readonly property int shownYear: shown.getFullYear()
    readonly property int shownMonth: shown.getMonth()

    function shiftMonth(delta) {
        root.shown = new Date(root.shownYear, root.shownMonth + delta, 1);
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate();
    }

    // Six Monday-first weeks, padded with the neighbouring months' days, so the
    // panel never changes height between months.
    readonly property var cells: {
        const offset = (new Date(shownYear, shownMonth, 1).getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(shownYear, shownMonth, 1 - offset + i));
        return out;
    }

    property real grabClearedAt: 0

    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: {
            root.grabClearedAt = Date.now();
            root.dismiss();
        }
    }

    function toggle() {
        if (root.visible) root.dismiss();
        else if (Date.now() - root.grabClearedAt > 300) root.reveal();
    }

    function reveal() {
        const mon = Hyprland.focusedMonitor;
        if (mon) {
            const match = Quickshell.screens.find(s => s.name === mon.name);
            if (match) root.screen = match;
        }
        root.shown = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1);
        root.visible = true;
        grab.active = true;
        keys.forceActiveFocus();
    }

    function dismiss() {
        grab.active = false;
        root.visible = false;
    }

    Rectangle {
        id: content
        width: parent.width
        height: body.implicitHeight
        radius: 14
        color: Theme.bg
        border.width: 1
        border.color: Theme.surface

        Item {
            id: keys
            focus: true
            Keys.onEscapePressed: root.dismiss()
            Keys.onLeftPressed: root.shiftMonth(-1)
            Keys.onRightPressed: root.shiftMonth(1)
            Keys.onUpPressed: root.shiftMonth(-12)
            Keys.onDownPressed: root.shiftMonth(12)
        }

        MouseArea {
            anchors.fill: parent
            onWheel: wheel => root.shiftMonth(wheel.angleDelta.y > 0 ? -1 : 1)
        }

        Column {
            id: body
            width: parent.width

            // ---- today ----
            Item {
                width: parent.width
                height: 92

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd")
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.5
                        color: Theme.accent
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "d MMMM yyyy")
                        font.family: Theme.font
                        font.pixelSize: 20
                        font.bold: true
                        color: Theme.fg
                    }
                }

                Text {
                    id: seconds
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    anchors.baseline: time.baseline
                    text: Qt.formatDateTime(clock.date, "ss")
                    font.family: Theme.monoFont
                    font.pixelSize: 12
                    color: Theme.fgFaint
                }

                Text {
                    id: time
                    anchors.right: seconds.left
                    anchors.rightMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 9
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    font.family: Theme.monoFont
                    font.pixelSize: 22
                    color: Theme.fgDim
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.surface
                }
            }

            // ---- month navigation ----
            Item {
                width: parent.width
                height: 52

                Rectangle {
                    id: title
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: titleText.implicitWidth + 16
                    height: 30
                    radius: 8
                    color: titleHover.hovered ? Theme.surface : "transparent"

                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: titleHover }

                    Text {
                        id: titleText
                        anchors.centerIn: parent
                        text: Qt.formatDate(root.shown, "MMMM") + "  "
                        font.family: Theme.font
                        font.pixelSize: 15
                        font.bold: true
                        color: Theme.fg

                        Text {
                            anchors.left: parent.right
                            anchors.baseline: parent.baseline
                            anchors.leftMargin: -4
                            text: root.shownYear
                            font.family: Theme.font
                            font.pixelSize: 15
                            color: Theme.fgFaint
                        }
                    }

                    // Clicking the title jumps back to the current month.
                    TapHandler {
                        onTapped: root.shown = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: [
                            { glyph: "", fallback: "<", delta: -1 },
                            { glyph: "", fallback: ">", delta: 1 }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: 30
                            height: 30
                            radius: 8
                            color: navHover.hovered ? Theme.surface : "transparent"

                            Behavior on color { ColorAnimation { duration: 120 } }

                            HoverHandler { id: navHover }

                            Text {
                                anchors.centerIn: parent
                                text: Theme.hasGlyphs ? parent.modelData.glyph : parent.modelData.fallback
                                font.family: Theme.monoFont
                                font.pixelSize: 12
                                color: navHover.hovered ? Theme.accent : Theme.fgDim
                            }

                            TapHandler { onTapped: root.shiftMonth(parent.modelData.delta) }
                        }
                    }
                }
            }

            // ---- weekday header ----
            Row {
                x: 16
                Repeater {
                    model: 7
                    delegate: Text {
                        required property int index
                        width: 44
                        horizontalAlignment: Text.AlignHCenter
                        // 2024-01-01 was a Monday.
                        text: Qt.formatDate(new Date(2024, 0, 1 + index), "ddd").slice(0, 2)
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.bold: true
                        font.capitalization: Font.AllUppercase
                        color: index >= 5 ? Theme.accentDim : Theme.fgFaint
                    }
                }
            }

            Item { width: 1; height: 6 }

            // ---- days ----
            Grid {
                x: 16
                columns: 7

                Repeater {
                    model: root.cells

                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index

                        readonly property bool inMonth: modelData.getMonth() === root.shownMonth
                        readonly property bool isToday: root.sameDay(modelData, clock.date)
                        readonly property bool weekend: index % 7 >= 5

                        width: 44
                        height: 40

                        HoverHandler { id: dayHover }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 34
                            height: 34
                            radius: 17
                            color: cell.isToday ? Theme.accent
                                : dayHover.hovered ? Theme.surface
                                : "transparent"

                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cell.modelData.getDate()
                            font.family: Theme.monoFont
                            font.pixelSize: 14
                            font.bold: cell.isToday
                            color: cell.isToday ? Theme.bg
                                : !cell.inMonth ? Theme.overlay
                                : cell.weekend ? Theme.fgDim
                                : Theme.fg
                        }
                    }
                }
            }

            Item { width: 1; height: 12 }
        }
    }
}
