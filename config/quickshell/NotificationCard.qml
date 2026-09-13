import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Item {
    id: root

    required property Notification notification

    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property bool low: notification?.urgency === NotificationUrgency.Low
    readonly property color tint: critical ? Theme.red : low ? Theme.overlay : Theme.accent

    // Low 5s, normal 8s, critical until closed. An
    // app asking for its own timeout (milliseconds) gets it, except on criticals.
    readonly property int lifetime: {
        if (critical) return 0;
        const t = notification?.expireTimeout ?? -1;
        if (t > 0) return t;
        return low ? 5000 : 8000;
    }

    readonly property var defaultAction: (notification?.actions ?? []).find(a => a.identifier === "default") ?? null
    readonly property var buttons: (notification?.actions ?? []).filter(a => a.identifier !== "default")

    // 0-100 "value" hint: volume/brightness style notifications draw a bar.
    readonly property var progressHint: notification?.hints?.value

    readonly property string iconSource: {
        const img = notification?.image ?? "";
        if (img) return img;
        const icon = notification?.appIcon ?? "";
        if (!icon) return "";
        if (icon.startsWith("/") || icon.includes("://")) return icon;
        return Quickshell.iconPath(icon, true);
    }

    implicitHeight: card.height
    height: implicitHeight

    // ---- life cycle ----
    property real life: 1
    property bool leaving: false

    NumberAnimation on life {
        id: lifeAnim
        running: root.lifetime > 0 && !root.leaving
        paused: running && hover.hovered
        from: 1
        to: 0
        duration: Math.max(1, root.lifetime)
        onFinished: if (root.life <= 0) root.close(false)
    }

    // A replacement (same id, new text) starts the clock again.
    Connections {
        target: root.notification
        function onSummaryChanged() { lifeAnim.restart(); }
        function onBodyChanged() { lifeAnim.restart(); }
    }

    function close(byUser) {
        if (root.leaving) return;
        root.leaving = true;
        root.closeByUser = byUser;
        leave.start();
    }
    property bool closeByUser: false

    SequentialAnimation {
        id: leave
        ParallelAnimation {
            NumberAnimation { target: card; property: "x"; to: card.width * 0.35; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: 160 }
        }
        ScriptAction {
            script: root.closeByUser ? Notifications.dismiss(root.notification)
                                     : Notifications.expire(root.notification)
        }
    }

    // ---- card ----
    Rectangle {
        id: card
        width: parent.width
        height: body.implicitHeight
        radius: Theme.radius + 4
        color: hover.hovered ? Theme.surface2 : Theme.surface
        border.width: 1
        border.color: root.critical ? Theme.red
            : Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.8)
        clip: true

        Behavior on color { ColorAnimation { duration: 120 } }

        // Slide in from the right on arrival.
        x: width * 0.35
        opacity: 0
        Component.onCompleted: enter.start()

        ParallelAnimation {
            id: enter
            NumberAnimation { target: card; property: "x"; to: 0; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 200 }
        }

        HoverHandler { id: hover }

        // Left: run the default action and close. Middle: close. Right: close all.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    Notifications.dismissAll();
                } else {
                    if (mouse.button === Qt.LeftButton && root.defaultAction)
                        root.defaultAction.invoke();
                    root.close(true);
                }
            }
        }

        // Urgency stripe.
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 14
            anchors.bottomMargin: 14
            anchors.leftMargin: 1
            width: 3
            radius: 1.5
            color: root.tint
        }

        Column {
            id: body
            width: parent.width
            topPadding: 14
            bottomPadding: 14
            spacing: 10

            Item {
                x: 16
                width: parent.width - 32
                height: Math.max(iconBox.height, textCol.implicitHeight)

                ClippingRectangle {
                    id: iconBox
                    width: 44
                    height: 44
                    radius: (notification?.image ?? "") ? 10 : 22
                    color: Theme.surface2

                    Image {
                        id: iconImg
                        anchors.fill: parent
                        anchors.margins: (root.notification?.image ?? "") ? 0 : 7
                        source: root.iconSource
                        sourceSize: Qt.size(88, 88)
                        fillMode: (root.notification?.image ?? "") ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: iconImg.status !== Image.Ready
                        text: root.critical ? "!" : (Theme.hasGlyphs ? "" : "i")
                        font.family: Theme.monoFont
                        font.pixelSize: 18
                        font.bold: root.critical
                        color: root.tint
                    }
                }

                Column {
                    id: textCol
                    anchors.left: iconBox.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    spacing: 3

                    Item {
                        width: parent.width
                        height: appName.implicitHeight

                        Text {
                            id: appName
                            anchors.left: parent.left
                            anchors.right: closeBtn.left
                            anchors.rightMargin: 8
                            elide: Text.ElideRight
                            text: root.notification?.appName || "Notification"
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.bold: true
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 1.2
                            color: root.critical ? Theme.red : root.low ? Theme.fgFaint : Theme.accent
                        }

                        Text {
                            id: closeBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: Theme.hasGlyphs ? "" : "x"
                            font.family: Theme.monoFont
                            font.pixelSize: 12
                            color: closeHover.hovered ? Theme.fg : Theme.fgFaint
                            opacity: hover.hovered ? 1 : 0

                            Behavior on opacity { NumberAnimation { duration: 120 } }

                            HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.close(true) }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: root.notification?.summary ?? ""
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 15
                        font.bold: true
                        color: root.low ? Theme.fgDim : Theme.fg
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: root.notification?.body ?? ""
                        textFormat: Text.StyledText
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        linkColor: Theme.accent
                        onLinkActivated: link => Qt.openUrlExternally(link)
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.fgDim
                    }
                }
            }

            // ---- value hint (volume, brightness, progress) ----
            Rectangle {
                visible: root.progressHint !== undefined && root.progressHint !== null
                x: 16
                width: parent.width - 32
                height: 6
                radius: 3
                color: Theme.surface2

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, Number(root.progressHint ?? 0) / 100))
                    height: parent.height
                    radius: parent.radius
                    color: root.tint
                }
            }

            // ---- actions ----
            Row {
                visible: root.buttons.length > 0
                x: 16
                width: parent.width - 32
                spacing: 8

                Repeater {
                    model: root.buttons

                    delegate: Rectangle {
                        id: btn
                        required property var modelData

                        width: (parent.width - 8 * (root.buttons.length - 1)) / root.buttons.length
                        height: 32
                        radius: 8
                        color: btnHover.hovered ? Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.2) : Theme.bg
                        border.width: 1
                        border.color: btnHover.hovered ? root.tint : Theme.overlay

                        Behavior on color { ColorAnimation { duration: 120 } }

                        HoverHandler { id: btnHover; cursorShape: Qt.PointingHandCursor }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: btn.modelData.text
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.bold: true
                            color: btnHover.hovered ? Theme.fg : Theme.fgDim
                        }

                        TapHandler {
                            onTapped: {
                                btn.modelData.invoke();
                                root.close(true);
                            }
                        }
                    }
                }
            }
        }

        // Time left, draining along the bottom edge; pauses while hovered.
        Rectangle {
            visible: root.lifetime > 0
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.bottomMargin: 1
            anchors.leftMargin: card.radius
            width: (parent.width - card.radius * 2) * root.life
            height: 2
            radius: 1
            color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.7)
        }
    }
}
