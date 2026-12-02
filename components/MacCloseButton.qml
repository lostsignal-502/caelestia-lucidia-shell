import QtQuick
import qs.services

Item {
    id: root

    property real buttonSize: 14
    property color baseColor: "#FF5F57"
    property color pressedColor: "#E0443E"
    property color glyphColor: "#4D0000"
    property bool showGlyphAlways: false
    property string tooltipText: ""

    signal clicked

    implicitWidth: buttonSize
    implicitHeight: buttonSize

    Rectangle {
        id: dot

        anchors.fill: parent
        radius: width / 2
        color: mouse.pressed ? root.pressedColor : root.baseColor
        border.width: 1
        border.color: Qt.alpha("#000000", 0.22)
        scale: mouse.pressed ? 0.88 : mouse.containsMouse ? 1.08 : 1.0

        // Glossy top-left Liquid Glass specular dot highlight
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: width / 2
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.alpha("#ffffff", mouse.containsMouse ? 0.45 : 0.30)
                }
                GradientStop {
                    position: 0.5
                    color: "transparent"
                }
                GradientStop {
                    position: 1.0
                    color: Qt.alpha("#000000", 0.10)
                }
            }
        }

        // Crisp macOS "×" close glyph on hover
        Item {
            anchors.centerIn: parent
            width: parent.width * 0.46
            height: width
            opacity: root.showGlyphAlways || mouse.containsMouse ? 1 : 0
            scale: root.showGlyphAlways || mouse.containsMouse ? 1 : 0.6

            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: Math.max(1.4, root.buttonSize * 0.11)
                radius: height / 2
                color: root.glyphColor
                rotation: 45
                antialiasing: true
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: Math.max(1.4, root.buttonSize * 0.11)
                radius: height / 2
                color: root.glyphColor
                rotation: -45
                antialiasing: true
            }

            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }

            Behavior on scale {
                Anim {
                    type: Anim.FastSpatial
                }
            }
        }

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        Behavior on color {
            CAnim {}
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        anchors.margins: -4 // Generous hit target
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
