import QtQuick

Rectangle {
    id: root
    visible: EarBattery.address !== ""
    implicitHeight: 140
    radius: Theme.radius
    color: Theme.surface

    Text {
        x: 12
        y: 8
        text: "Nothing Ear (3)"
        font.family: Theme.font
        font.pixelSize: 12
        font.bold: true
        color: Theme.fg
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 8
        text: "↻  Refresh"
        font.family: Theme.font
        font.pixelSize: 11
        color: hover.hovered ? Theme.accent : Theme.fgDim
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: EarBattery.refresh() }
    }

    // Black Ear (3) product artwork from https://us.nothing.tech/products/ear-3?Colour=Black
    Image {
        id: product
        cache: false
        onStatusChanged: {
            if (status === Image.Ready) console.info("Ear (3) black product image loaded", source)
        }
        x: 7
        y: 29
        width: 104
        height: 104
        fillMode: Image.PreserveAspectFit
        mipmap: true
        asynchronous: true
        source: root.visible ? "https://cdn.shopify.com/s/files/1/0579/8091/1768/files/Ear3-black.png?crop=center&height=144&v=1758098163&width=144" : ""
    }

    Item {
        anchors.fill: product
        visible: product.status !== Image.Ready
        Loader { x: 0; y: 1; sourceComponent: bud; property bool rightBud: false }
        Loader {
            x: 44; y: 1
            sourceComponent: bud
            property bool rightBud: true
            transform: Scale { origin.x: 30; xScale: -1 }
        }
        Loader { x: 22; y: 54; sourceComponent: chargingCase }
    }

    Column {
        x: 123
        y: 30
        width: root.width - x - 14
        Repeater {
            model: ["Left", "Right", "Case"]
            delegate: Item {
                id: cell
                required property int index
                required property string modelData
                readonly property int level: EarBattery.levels[index] ?? -1
                readonly property bool cached: index === 2 && EarBattery.levels[3] === true
                readonly property color ink: cached || level < 0 ? Theme.fgFaint
                    : level <= 15 ? Theme.red : level <= 30 ? Theme.yellow : Theme.accent
                width: parent.width
                height: 34
                Text {
                    text: cell.cached ? "Case · last seen" : cell.modelData
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: 11
                }
                Text {
                    anchors.right: parent.right
                    text: cell.level < 0 ? "—" : cell.level + "%"
                    color: cell.cached || cell.level < 0 ? Theme.fgDim : Theme.fg
                    font.family: Theme.monoFont
                    font.pixelSize: 13
                    font.bold: true
                }
                Rectangle {
                    y: 21
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.overlay
                    Rectangle {
                        width: parent.width * Math.max(0, cell.level) / 100
                        height: parent.height
                        radius: 2
                        color: cell.ink
                    }
                }
            }
        }
    }

    Gradient {
        id: graphite
        GradientStop { position: 0; color: "#777c82" }
        GradientStop { position: 0.54; color: "#222529" }
        GradientStop { position: 1; color: "#08090a" }
    }

    Component {
        id: bud
        Item {
            width: 60
            height: 48
            rotation: -17
            Rectangle { gradient: graphite
                x: 12; y: 7; width: 15; height: 16; radius: 6
                rotation: 20
                Rectangle { x: 1; y: 3; width: 4; height: 10; radius: 2; color: "#60676c" }
            }
            Rectangle { gradient: graphite
                x: 21; y: 2; width: 27; height: 27; radius: 13
                Rectangle { x: 5; y: 5; width: 7; height: 3; radius: 2; color: "#08090a" }
            }
            Rectangle {
                x: 33; y: 7; width: 13; height: 41; radius: 6
                color: "#17191c"
                border.color: "#83888e"
                Rectangle { x: 2; y: 4; width: 9; height: 13; radius: 4; color: "#111518" }
                Rectangle { x: 4; y: 6; width: 5; height: 5; radius: 3; color: parent.parent.parent.rightBud ? "#ff5049" : "#f7fafb" }
                Rectangle { x: 3; y: 20; width: 2; height: 12; radius: 1; color: "#aebac0" }
                Rectangle { x: 7; y: 20; width: 2; height: 8; color: "#636b70" }
                Rectangle { x: 4; y: 35; width: 5; height: 2; radius: 1; color: "#ccd2d6" }
            }
        }
    }

    Component {
        id: chargingCase
        Item {
            width: 60
            height: 48
            Rectangle {
                y: 3; width: 60; height: 43; radius: 13
                color: "#33373b"
                border.color: "#868c91"
                Rectangle { gradient: graphite
                    x: 3; y: 3; width: 54; height: 37; radius: 10
                    Rectangle { y: 12; width: 54; height: 1; color: "#757e84" }
                    Rectangle { x: 17; y: 16; width: 20; height: 7; radius: 4; color: "#090a0b"
                        Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Theme.accent }
                    }
                    Rectangle { x: 22; y: 31; width: 10; height: 3; radius: 2; color: "#626a70" }
                }
            }
        }
    }
}
