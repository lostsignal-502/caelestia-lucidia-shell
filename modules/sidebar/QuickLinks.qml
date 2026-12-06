pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.nexus
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property ScreenState screenState

    spacing: Tokens.spacing.small

    Repeater {
        model: [
            { icon: "folder_open", title: Tr.tr("Home folder"), run: () => Qt.openUrlExternally("file://" + Paths.home) },
            { icon: "terminal", title: Tr.tr("Terminal"), run: () => Quickshell.execDetached(GlobalConfig.general.apps.terminal) },
            { icon: "settings", title: Tr.tr("Lucidia settings"), run: () => WindowFactory.create() },
            { icon: "grid_view", title: Tr.tr("Task View"), run: () => LucidiaState.toggleWorkspaceExpose() },
            { icon: "desktop_windows", title: root.screenState.desktopShown ? Tr.tr("Return to workspace") : Tr.tr("Show desktop"), run: () => root.screenState.toggleDesktop() },
            { icon: "power_settings_new", title: Tr.tr("Power and session"), run: () => { root.screenState.session = true; } }
        ]

        IconTextButton {
            required property var modelData

            Layout.fillWidth: true
            icon: modelData.icon
            text: modelData.title
            type: IconTextButton.Tonal
            onClicked: {
                root.screenState.sidebar = false;
                modelData.run();
            }
        }
    }
}
