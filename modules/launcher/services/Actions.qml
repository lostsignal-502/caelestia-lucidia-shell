pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.services
import qs.utils
import qs.modules.launcher

Searcher {
    id: root

    function transformSearch(search: string): string {
        return search.slice(GlobalConfig.launcher.actionPrefix.length);
    }

    list: variants.instances
    useFuzzy: GlobalConfig.launcher.useFuzzy.actions

    Variants {
        id: variants

        model: {
            const enableDangerous = GlobalConfig.launcher.enableDangerousActions;
            const builtIn = [
                ...(!GlobalConfig.sidebar.enabled ? [] : [
                    { name: Tr.tr("Quick links"), description: Tr.tr("Open shortcuts for desktop and system tools"), icon: "bolt", run: screen => screen.openQuickTools(4) },
                    { name: Tr.tr("Quick tools"), description: Tr.tr("Open sidebar shortcuts"), icon: "widgets", run: screen => screen.openQuickTools(0) },
                    { name: Tr.tr("App pairs"), description: Tr.tr("Open saved app combinations"), icon: "splitscreen", run: screen => screen.openQuickTools(1) },
                    { name: Tr.tr("Snap layouts"), description: Tr.tr("Place the active window in a split or corner"), icon: "view_quilt", run: screen => screen.openQuickTools(3) },
                    { name: Tr.tr("File shelf"), description: Tr.tr("Open saved file shortcuts"), icon: "folder_open", run: screen => screen.openQuickTools(2) }
                ]),
                { name: Tr.tr("New desktop"), description: Tr.tr("Open an empty numbered workspace"), icon: "add_to_queue", run: () => Hypr.focusDesktopWorkspace(String(Hypr.nextFreeWorkspace())) },
                { name: Tr.tr("Show desktop"), description: Tr.tr("Switch between the desktop and your workspace"), icon: "desktop_windows", run: screen => screen.toggleDesktop() },
                { name: Tr.tr("Clipboard history"), description: Tr.tr("Browse copied text"), icon: "content_paste", run: () => LucidiaState.toggleClipboard() },
                { name: Tr.tr("Scratchpad"), description: Tr.tr("Open your quick notes"), icon: "edit_note", run: () => LucidiaState.toggleScratchpad() },
                { name: Tr.tr("Task view"), description: Tr.tr("Switch between windows and workspaces"), icon: "grid_view", run: () => LucidiaState.toggleWorkspaceExpose() },
                { name: Tr.tr("Audio mixer"), description: Tr.tr("Adjust volume per app"), icon: "tune", run: () => LucidiaState.toggleAudioMixer() },
                { name: Tr.tr("Emoji picker"), description: Tr.tr("Find and copy an emoji"), icon: "emoji_emotions", run: () => LucidiaState.toggleEmojiPicker() },
                { name: Tr.tr("Start 25-minute focus timer"), description: Tr.tr("Show a countdown in the bar"), icon: "timer", run: () => LucidiaState.startFocus(25) },
                ...[15, 25, 50].map(minutes => ({
                    name: Tr.tr("Start %1-minute quiet focus").arg(minutes),
                    description: Tr.tr("Silence popups while the focus timer runs"),
                    icon: "timer",
                    run: () => LucidiaState.startQuietFocus(minutes)
                })),
                { name: Tr.tr("Start stopwatch"), description: Tr.tr("Show elapsed time in the bar"), icon: "timer", run: () => LucidiaState.startStopwatch() },
                { name: Tr.tr("Move floating bar"), description: Tr.tr("Switch between the top and bottom of the screen"), icon: "swap_vert", run: () => { LucidiaState.barAtBottom = !LucidiaState.barAtBottom; } },
                ...[10, 30, 60].map(minutes => ({
                    name: Tr.tr("Pause notifications for %1 minutes").arg(minutes),
                    description: Tr.tr("Keep incoming notifications in the sidebar"),
                    icon: "snooze",
                    run: () => Notifs.pauseFor(minutes)
                })),
                { name: Tr.tr("End notification pause"), description: Tr.tr("Cancel the current timed pause"), icon: "notifications_active", run: () => Notifs.resumePopups() }
            ];

            return builtIn.concat(GlobalConfig.launcher.actions.values.filter(a => a.enabled && (enableDangerous || !a.dangerous)));
        }

        Action {}
    }

    component Action: QtObject {
        required property var modelData
        readonly property string name: modelData.name ? (modelData.run ? modelData.name : Tr.trMarked(modelData.name)) : Tr.trCtx("Unnamed", "launcher action with no name")
        readonly property string desc: modelData.description ? (modelData.run ? modelData.description : Tr.trMarked(modelData.description)) : Tr.trCtx("No description", "launcher action with no description")
        readonly property string icon: modelData.icon ?? "help_outline"
        readonly property list<string> command: modelData.command ?? []
        readonly property bool enabled: modelData.enabled ?? true
        readonly property bool dangerous: modelData.dangerous ?? false

        function onClicked(list: AppList): void {
            if (modelData.run) {
                list.screenState.launcher = false;
                modelData.run(list.screenState);
                return;
            }

            if (command.length === 0)
                return;

            if (command[0] === "autocomplete" && command.length > 1) {
                list.search.text = `${GlobalConfig.launcher.actionPrefix}${command[1]} `;
            } else if (command[0] === "setMode" && command.length > 1) {
                list.screenState.launcher = false;
                Colours.setMode(command[1]);
            } else {
                list.screenState.launcher = false;
                if (!SessionManager.exec(command))
                    Quickshell.execDetached(command);
            }
        }
    }
}
