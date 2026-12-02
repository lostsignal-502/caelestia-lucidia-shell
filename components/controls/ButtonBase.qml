import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    enum ButtonType {
        Filled,
        Tonal,
        Text
    }

    property bool checked
    property alias disabled: stateLayer.disabled
    property bool isToggle
    property bool isRound

    property bool radiusMorph: true
    property alias shapeMorph: stateLayer.shapeMorph
    property bool fillWidth // For ButtonRow

    property font font: Tokens.font.body.small
    property int type: ButtonBase.Filled

    property real padding
    property real horizontalPadding: padding
    property real verticalPadding: padding

    readonly property alias pressed: stateLayer.pressed
    readonly property alias hovered: stateLayer.containsMouse
    readonly property alias stateLayer: stateLayer
    readonly property alias radiusAnim: radiusAnim

    property color activeColour
    property color inactiveColour
    property color activeOnColour
    property color inactiveOnColour
    property color disabledColour: Qt.alpha(Colours.palette.m3onSurface, 0.1)
    property color disabledOnColour: Qt.alpha(Colours.palette.m3onSurface, 0.38)

    property bool internalChecked
    property real shapeMorphExpansion: shapeMorph && pressed ? 24 : 0 // Apparently it's always 24px no matter the width of the button
    readonly property color onColour: disabled ? disabledOnColour : internalChecked ? activeOnColour : inactiveOnColour

    property real pressedRadius: Tokens.rounding.small
    property real checkedRadius: Tokens.rounding.medium
    property real defaultRadius: Tokens.rounding.large

    signal clicked

    onCheckedChanged: internalChecked = checked

    radius: {
        if (radiusMorph && pressed)
            return pressedRadius;
        if (internalChecked)
            return checkedRadius;
        if (isRound)
            return (height || implicitHeight) / 2 * Math.min(1, Tokens.rounding.scale);
        return defaultRadius;
    }
    color: type === ButtonBase.Text ? "transparent" : disabled ? disabledColour : internalChecked ? activeColour : inactiveColour
    border.width: Colours.glass.enabled && type !== ButtonBase.Text ? 1 : 0
    border.color: {
        if (!Colours.glass.enabled || type === ButtonBase.Text)
            return "transparent";
        if (disabled)
            return Colours.glass.borderSubtle;
        if (pressed || hovered || internalChecked)
            return Colours.glass.borderStrong;
        return Colours.glass.border;
    }
    scale: Colours.glass.enabled && pressed && !disabled ? 0.965 : 1.0

    // Make size required so we don't forget to set it
    required implicitWidth
    required implicitHeight

    // Subtle top specular catch on Liquid Glass buttons
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        visible: Colours.glass.enabled && root.type !== ButtonBase.Text && !root.disabled
        radius: Math.max(0, root.radius - 1)
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.alpha("#ffffff", root.hovered ? (Colours.light ? 0.24 : 0.12) : (Colours.light ? 0.14 : 0.06))
            }
            GradientStop {
                position: 0.35
                color: "transparent"
            }
        }
    }

    Behavior on border.color {
        CAnim {}
    }

    Behavior on scale {
        Anim {
            type: Anim.FastSpatial
        }
    }

    StateLayer {
        id: stateLayer

        color: root.internalChecked ? root.activeOnColour : root.inactiveOnColour
        disabled: root.disabled
        onClicked: {
            if (root.isToggle)
                root.internalChecked = !root.internalChecked;
            root.clicked();
        }
    }

    Behavior on radius {
        Anim {
            id: radiusAnim

            type: Anim.DefaultEffects
        }
    }

    Behavior on shapeMorphExpansion {
        Anim {
            type: Anim.FastSpatial
        }
    }
}
