import QtQuick
import QtQuick.Shapes

// Dot + three signal arcs, hand-drawn (geometry lifted from KDE Breeze's
// network-wireless-* symbolic icons) so it always renders crisply in the
// exact theme colour, independent of whatever icon theme is installed.
Item {
    id: root

    property real strength: 0    // 0.0-1.0, as Quickshell.Networking reports it
    property int level: strength >= 0.8 ? 3 : strength >= 0.55 ? 2 : strength >= 0.3 ? 1 : 0   // 0-3 lit arcs, innermost first
    property bool connected: true
    property bool connecting: false   // pulses the dot instead of showing a level
    property color activeColor: Theme.fg
    property color dimColor: Theme.fgDim
    property color offColor: Theme.overlay

    implicitWidth: 18
    implicitHeight: 18

    readonly property color lit: root.connected ? root.activeColor : root.offColor
    readonly property color dim: root.connected ? root.dimColor : root.offColor

    SequentialAnimation on opacity {
        running: root.connecting
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.opacity = 1
        NumberAnimation { to: 0.35; duration: 500; easing.type: Easing.InOutQuad }
        NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutQuad }
    }

    Shape {
        id: shape
        width: 22
        height: 22
        scale: root.width / 22
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        ShapePath {
            fillColor: root.connected && root.level >= 3 ? root.lit : root.dim
            strokeColor: "transparent"
            PathSvg { path: "M 11 2.5 C 6.845 2.5 3.0940625 4.1715625 0.3828125 6.8828125 L 1.0917969 7.5917969 C 3.6222969 5.0612969 7.122 3.5 11 3.5 C 14.878 3.5 18.377703 5.0612969 20.908203 7.5917969 L 21.617188 6.8828125 C 18.905938 4.1715625 15.155 2.5 11 2.5 z" }
        }
        ShapePath {
            fillColor: root.connected && root.level >= 2 ? root.lit : root.dim
            strokeColor: "transparent"
            PathSvg { path: "M 11 6.5 C 7.953 6.5 5.2030936 7.7265937 3.2148438 9.7148438 L 3.921875 10.421875 C 5.729375 8.614365 8.23 7.5 11 7.5 C 13.77 7.5 16.270615 8.614365 18.078125 10.421875 L 18.785156 9.7148438 C 16.796906 7.7265936 14.047 6.5 11 6.5 z" }
        }
        ShapePath {
            fillColor: root.connected && root.level >= 1 ? root.lit : root.dim
            strokeColor: "transparent"
            PathSvg { path: "M 11 10.5 C 9.061 10.5 7.3101719 11.279672 6.0449219 12.544922 L 6.7539062 13.253906 C 7.8384063 12.169406 9.338 11.5 11 11.5 C 12.662 11.5 14.161594 12.169406 15.246094 13.253906 L 15.955078 12.544922 C 14.689828 11.279672 12.939 10.5 11 10.5 z" }
        }
        ShapePath {
            fillColor: root.lit
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            PathSvg { path: "M 11 14.5 C 9.892004 14.5 9 15.392004 9 16.5 C 9 17.607996 9.892004 18.5 11 18.5 C 12.107996 18.5 13 17.607996 13 16.5 C 13 15.392004 12.107996 14.5 11 14.5 z M 11 15.5 C 11.554 15.5 12 15.946 12 16.5 C 12 17.054 11.554 17.5 11 17.5 C 10.446 17.5 10 17.054 10 16.5 C 10 15.946 10.446 15.5 11 15.5 z" }
        }
    }
}
