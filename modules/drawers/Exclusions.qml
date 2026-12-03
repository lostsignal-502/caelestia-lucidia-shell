pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components.containers
import qs.services
import qs.modules.bar as Bar

Scope {
    id: root

    required property ShellScreen screen
    required property Bar.BarWrapper bar

    // Dynamic Top/Bottom exclusion zone following LucidiaState.barAtBottom
    StyledWindow {
        screen: root.screen
        name: "topbar-exclusion"
        anchors.top: !LucidiaState.barAtBottom
        anchors.bottom: LucidiaState.barAtBottom
        exclusiveZone: root.bar.exclusiveZone
        mask: Region {}
        implicitWidth: 1
        implicitHeight: 1
    }
}
