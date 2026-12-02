pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import M3Shapes
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.effects
import qs.components.images
import qs.services

Item {
    id: root

    readonly property alias shape: shape

    property bool hadPrevious
    property color fallbackColour: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

    // Slight glow to separate from bg
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        blurMax: 1
        shadowColor: Colours.palette.m3outline
        shadowOpacity: 0.3
    }

    Behavior on fallbackColour {
        CAnim {}
    }

    Item {
        id: shapeWrapper

        anchors.fill: parent
        layer.enabled: true
        opacity: root.fallbackColour.a

        StyledRect {
            id: shape

            property int shape: 0

            // Exact radial distance from center to rounded-rect edge for audio visualiser bars
            function distanceAtAngle(angleDeg: real): real {
                const rad = angleDeg * Math.PI / 180;
                const ca = Math.abs(Math.cos(rad));
                const sa = Math.abs(Math.sin(rad));
                const half = Math.max(1, width / 2);
                const r = Math.min(radius, half);
                const inner = half - r;
                const distBox = half / Math.max(ca, sa, 1e-4);
                const px = distBox * ca;
                const py = distBox * sa;
                if (px <= inner || py <= inner)
                    return distBox;
                // Intersect ray with corner arc centered at (inner, inner) of radius r
                const b = inner * (ca + sa);
                const c = inner * inner * 2 - r * r;
                const disc = Math.max(0, b * b - c);
                return b + Math.sqrt(disc);
            }

            anchors.fill: parent
            radius: Colours.glass.enabled ? Tokens.rounding.extraLarge : width / 2
            color: Qt.alpha(root.fallbackColour, 1)
        }
    }

    // Crisp Liquid Glass specular rim around cover art
    Rectangle {
        anchors.fill: parent
        z: 5
        visible: Colours.glass.enabled
        radius: Tokens.rounding.extraLarge
        color: "transparent"
        border.width: 1
        border.color: Colours.glass.borderStrong
    }

    MaterialIcon {
        anchors.centerIn: parent

        grade: 200
        text: image.status === Image.Error ? "broken_image" : "art_track"
        color: Colours.palette.m3onSurfaceVariant
        fontStyle: Tokens.font.icon.size((parent.width * 0.35) || 1).build()
        opacity: image.status === Image.Null || image.status === Image.Error ? 1 : 0
        animate: true

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        anchors.centerIn: parent
        asynchronous: true
        active: opacity > 0
        opacity: image.status === Image.Loading ? 1 : 0

        sourceComponent: LoadingIndicator {
            implicitSize: root.width * 0.3
            color: Colours.palette.m3primaryContainer
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    FadeImage {
        id: image

        anchors.fill: parent

        source: Players.getArtUrl(Players.active)

        layer.enabled: true
        layer.effect: Mask {
            maskSource: shapeWrapper
        }
    }
}
