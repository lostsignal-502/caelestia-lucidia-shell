pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.utils
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property bool disabled: Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int topMargin: 10
    readonly property int sideMargin: 16
    readonly property int barHeight: 42
    readonly property int clampedWidth: 0
    readonly property int exclusiveZone: !disabled && !fullscreen && (Config.bar.persistent || screenState.bar) ? (barHeight + topMargin + 6) : 0
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property bool isHovered

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(pos: real): void {
        (content.item as Bar)?.checkPopout(pos);
    }

    function handleWheel(pos: real, angleDelta: point): void {
        (content.item as Bar)?.handleWheel(pos, angleDelta);
    }

    clip: false
    visible: height > 1
    implicitHeight: shouldBeVisible ? barHeight : 0
    opacity: shouldBeVisible ? 1 : 0

    Behavior on implicitHeight {
        Anim {
            type: Anim.FastSpatial
        }
    }

    Behavior on opacity {
        Anim {
            type: Anim.FastEffects
        }
    }

    Loader {
        id: content

        anchors.fill: parent
        active: root.shouldBeVisible || root.visible

        sourceComponent: Bar {
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts
            fullscreen: root.fullscreen
        }
    }
}
