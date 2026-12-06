import QtQuick
import qs.services

StyledRect {
    id: root

    // 0 = recessed subtle tint (tracks/wells), 1 = inner bento card (clean tonal wash), 2 = elevated floating pill/control
    property int glassLevel: 1
    property bool glassHighlight: glassLevel >= 2

    radius: glassLevel >= 2 ? 12 : 16

    color: {
        if (!Colours.glass.enabled)
            return Colours.tPalette.m3surfaceContainer;
        if (glassLevel <= 0)
            return Colours.glass.surfaceSubtle;
        if (glassLevel >= 2)
            return Colours.glass.surfaceElevated;
        return Colours.glass.cardSurface;
    }

    border.width: Colours.glass.enabled ? 1 : 0
    border.color: glassLevel >= 2 ? Colours.glass.border : Colours.glass.borderSubtle

    // Ultra-subtle specular top catch ONLY on elevated floating pills (level >= 2), never plastic gradients on cards
    Rectangle {
        anchors.fill: parent
        anchors.margins: root.border.width
        visible: Colours.glass.enabled && root.glassHighlight
        radius: Math.max(0, root.radius - root.border.width)
        topLeftRadius: Math.max(0, root.topLeftRadius - root.border.width)
        topRightRadius: Math.max(0, root.topRightRadius - root.border.width)
        bottomLeftRadius: Math.max(0, root.bottomLeftRadius - root.border.width)
        bottomRightRadius: Math.max(0, root.bottomRightRadius - root.border.width)

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Colours.glass.highlight
            }
            GradientStop {
                position: 0.18
                color: "transparent"
            }
            GradientStop {
                position: 1.0
                color: "transparent"
            }
        }
    }

    Behavior on border.color {
        CAnim {}
    }
}
