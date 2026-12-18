import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Bar indicator for the laptop battery. Hidden entirely on machines without
// one -- a desktop has no laptop battery, so the row stays as it was. The
// fixed width reserves room for "100%" and keeps the tray from shifting as
// the digit count changes.
Rectangle {
    id: root

    // UPower's display device is the battery the system considers primary.
    // `isLaptopBattery` is true only for a power-supplying battery, so a UPS
    // or a wireless mouse's battery does not put this widget on the bar.
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool onLaptop: battery !== null && battery.ready
        && battery.isLaptopBattery && battery.isPresent

    readonly property int percent: Math.max(0, Math.min(100,
        Math.round((battery?.percentage ?? 0) * 100)))
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
        || battery?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: battery?.state === UPowerDeviceState.FullyCharged
    readonly property bool low: !charging && !full && percent <= 15
    readonly property bool medium: !charging && !full && !low && percent <= 30

    // md-battery_* glyphs. Written literally because \\u escapes only reach
    // the BMP and these sit above it. Charging gets the bolt variants, with
    // the level brackets chosen from the same thresholds as the plain set.
    readonly property string glyph: {
        if (!Theme.hasGlyphs) return root.charging ? "CHG" : "BAT";
        const p = root.percent;
        if (root.charging) {
            if (p >= 95) return "\uf0085"; // md-battery_charging_100
            if (p >= 85) return "\uf008b"; // md-battery_charging_90
            if (p >= 75) return "\uf008a"; // md-battery_charging_80
            if (p >= 65) return "\uf089e"; // md-battery_charging_70
            if (p >= 55) return "\uf0089"; // md-battery_charging_60
            if (p >= 45) return "\uf089d"; // md-battery_charging_50
            if (p >= 35) return "\uf0088"; // md-battery_charging_40
            if (p >= 25) return "\uf0087"; // md-battery_charging_30
            if (p >= 15) return "\uf0086"; // md-battery_charging_20
            if (p >= 5) return "\uf089c";  // md-battery_charging_10
            return "\uf0084";              // md-battery_charging
        }
        if (p >= 95) return "\uf0079"; // md-battery
        if (p >= 85) return "\uf0082"; // md-battery_90
        if (p >= 75) return "\uf0081"; // md-battery_80
        if (p >= 65) return "\uf0080"; // md-battery_70
        if (p >= 55) return "\uf007f"; // md-battery_60
        if (p >= 45) return "\uf007e"; // md-battery_50
        if (p >= 35) return "\uf007d"; // md-battery_40
        if (p >= 25) return "\uf007c"; // md-battery_30
        if (p >= 15) return "\uf007b"; // md-battery_20
        if (p >= 5) return "\uf007a";  // md-battery_10
        return "\uf008e";              // md-battery_outline
    }

    readonly property color iconColor: root.charging || root.full ? Theme.accent
        : root.low ? Theme.red
        : root.medium ? Theme.yellow
        : Theme.accent

    readonly property color valueColor: root.low ? Theme.red
        : root.medium ? Theme.yellow
        : Theme.fg

    visible: root.onLaptop
    implicitWidth: iconMetrics.advanceWidth + content.spacing
        + percentMetrics.advanceWidth + 27
    implicitHeight: 37
    radius: Theme.radius
    color: "transparent"

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 11

        Text {
            id: iconText
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            font.family: Theme.monoFont
            // md-battery* fills 0.832 of the em box, the same ratio as
            // md-bluetooth, so the same pixelSize keeps the ink height equal
            // to the other status glyphs in the bar.
            font.pixelSize: Theme.hasGlyphs ? 25 : 17
            font.bold: !Theme.hasGlyphs
            color: root.iconColor

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            id: percentText
            anchors.verticalCenter: parent.verticalCenter
            text: root.percent + "%"
            font.family: Theme.monoFont
            font.pixelSize: 20
            color: root.valueColor

            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    TextMetrics {
        id: iconMetrics
        font: iconText.font
        text: Theme.hasGlyphs ? "\uf0079" : "BAT"
    }

    TextMetrics {
        id: percentMetrics
        font: percentText.font
        text: "100%"
    }
}
