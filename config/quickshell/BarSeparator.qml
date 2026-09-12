import QtQuick
import QtQuick.Layouts

// Vertical hairline between groups in the bar. `overlay` is the palette's
// borders-and-hairlines role, and this is exactly that job -- it is never
// legible as a mark, only as a division.
//
// Half the pill height rather than the full bar: a rule that reaches the
// edges would read as a wall between two bars instead of a seam inside one.
Rectangle {
    implicitWidth: 1
    implicitHeight: 18
    color: Theme.overlay
    Layout.alignment: Qt.AlignVCenter
}
