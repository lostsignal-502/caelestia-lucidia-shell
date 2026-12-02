import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

RectangularShadow {
    property int level
    property real dp: [0, 1, 3, 6, 8, 12][level]

    color: Colours.glass.enabled ? Colours.glass.shadow : Qt.alpha(Colours.palette.m3shadow, 0.7)
    blur: Colours.glass.enabled ? (dp * 7) ** 0.75 : (dp * 5) ** 0.7
    spread: Colours.glass.enabled ? -dp * 0.15 : -dp * 0.3 + (dp * 0.1) ** 2
    offset.y: Colours.glass.enabled ? dp * 0.7 : dp / 2

    Behavior on dp {
        Anim {
            type: Anim.SlowEffects
        }
    }
}
