pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.bar as Bar

Region {
    id: root

    required property Bar.BarWrapper bar
    required property Panels panels
    required property var win

    // Combine only the visible floating bar and active floating panels;
    // the rest of the screen passes clicks straight through to Hyprland windows.
    x: bar.visible ? bar.x : 0
    y: bar.visible ? bar.y : 0
    width: bar.visible ? bar.width : 0
    height: bar.visible ? bar.height : 0
    intersection: Intersection.Combine

    R {
        panel: root.panels.dashboard
        active: root.panels.dashboard.visible
    }

    R {
        panel: root.panels.launcher
        active: root.panels.launcher.visible
    }

    R {
        panel: root.panels.sessionWrapper
        active: root.panels.session.visible
    }

    R {
        panel: root.panels.sidebar
        active: root.panels.sidebar.visible
    }

    R {
        panel: root.panels.osdWrapper
        active: root.panels.osd.visible
    }

    R {
        panel: root.panels.notifications
        active: root.panels.notifications.visible && root.panels.notifications.height > 0
    }

    R {
        panel: root.panels.utilities
        active: root.panels.utilities.visible
    }

    R {
        panel: root.panels.popoutsWrapper
        active: root.panels.popouts.hasCurrent
    }

    R {
        panel: root.panels.glassStudio
        active: root.panels.glassStudio.visible
    }

    R {
        panel: root.panels.workspaceExpose
        active: root.panels.workspaceExpose.visible
    }

    R {
        panel: root.panels.clipboardSheet
        active: root.panels.clipboardSheet.visible
    }

    R {
        panel: root.panels.scratchpadSheet
        active: root.panels.scratchpadSheet.visible
    }

    R {
        panel: root.panels.emojiPickerSheet
        active: root.panels.emojiPickerSheet.visible
    }

    R {
        panel: root.panels.audioMixerSheet
        active: root.panels.audioMixerSheet.visible
    }

    R {
        panel: root.panels.bluetoothSheet
        active: root.panels.bluetoothSheet.visible
    }

    // macOS Hot Corners input regions (6x6px at top-left & top-right when enabled)
    Region {
        x: 0
        y: 0
        width: LucidiaState.hotCornersEnabled ? 6 : 0
        height: LucidiaState.hotCornersEnabled ? 6 : 0
        intersection: Intersection.Combine
    }

    Region {
        x: root.win.width - 6
        y: 0
        width: LucidiaState.hotCornersEnabled ? 6 : 0
        height: LucidiaState.hotCornersEnabled ? 6 : 0
        intersection: Intersection.Combine
    }

    component R: Region {
        required property Item panel
        property bool active: true

        x: active ? (root.panels.x + panel.x) : 0
        y: active ? (root.panels.y + panel.y) : 0
        width: active ? Math.max(0, panel.width) : 0
        height: active ? Math.max(0, panel.height) : 0
        intersection: Intersection.Combine
    }
}
