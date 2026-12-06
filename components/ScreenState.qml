import Quickshell
import Quickshell.Hyprland
import qs.services

PersistentProperties {
    required property ShellScreen modelData

    // Drawer visibilities
    property bool bar
    property bool osd
    property bool session
    property bool launcher
    property bool dashboard
    property bool utilities
    property bool sidebar
    property int sidebarPage
    property int quickToolsPage
    property HyprlandToplevel snapTarget

    readonly property HyprlandMonitor desktopMonitor: Hypr.monitorFor(modelData)
    property string desktopWorkspaceName
    readonly property bool desktopShown: desktopWorkspaceName !== "" && desktopMonitor?.activeWorkspace?.name === desktopWorkspaceName
    property string previousWorkspace
    property string previousSpecialWorkspace

    function toggleDesktop(): void {
        const monitor = desktopMonitor;
        const current = monitor?.activeWorkspace;
        if (!current)
            return;

        if (desktopShown) {
            if (!previousWorkspace)
                return;
            Hypr.focusDesktopWorkspace(previousWorkspace);
            if (previousSpecialWorkspace)
                Hypr.toggleSpecial(previousSpecialWorkspace);
            return;
        }

        previousWorkspace = current.id > 0 ? String(current.id) : "name:" + current.name;
        previousSpecialWorkspace = Hypr.trimWsName(monitor.lastIpcObject?.specialWorkspace?.name ?? "");
        if (previousSpecialWorkspace)
            Hypr.toggleSpecial(previousSpecialWorkspace);
        const baseName = "lucidia-desktop-" + monitor.id;
        const occupied = new Set(Hypr.workspaces.values.filter(workspace => workspace.toplevels.values.length > 0).map(workspace => workspace.name));
        let destination = baseName;
        for (let suffix = 2; occupied.has(destination); suffix++)
            destination = baseName + "-" + suffix;
        desktopWorkspaceName = destination;
        Hypr.focusDesktopWorkspace("name:" + destination);
    }

    function openQuickTools(page: int): void {
        if (page === 3)
            snapTarget = Hypr.activeToplevel;
        quickToolsPage = page;
        sidebarPage = 1;
        sidebar = true;
    }

    // Dashboard state
    property bool desktopToolsExpanded
    property int dashboardTab
    property date dashboardDate: new Date()
}
