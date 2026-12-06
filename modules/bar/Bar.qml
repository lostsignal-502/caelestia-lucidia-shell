pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import Caelestia.State
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.bar.components
import qs.modules.bar.components.status
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property int activeWsId: monitor?.activeWorkspace?.id ?? 1
    readonly property int shownWorkspaces: Math.max(5, Config.bar.workspaces.shown)

    readonly property string activeTitle: {
        const title = Hypr.activeToplevel?.title;
        if (!title)
            return "Lucidia";
        const parts = title.split(/\s+[\-\u2013\u2014]\s+/);
        return parts.length > 1 ? parts[parts.length - 1].trim() : title;
    }

    function formatSpeed(bytesPerSec: real): string {
        if (bytesPerSec >= 1048576)
            return `${(bytesPerSec / 1048576).toFixed(1)}M`;
        if (bytesPerSec >= 1024)
            return `${Math.round(bytesPerSec / 1024)}K`;
        return `${Math.round(bytesPerSec)}B`;
    }

    function closeTray(): void {}
    function checkPopout(pos: real): void {}
    function handleWheel(pos: real, angleDelta: point): void {}

    ServiceRef {
        service: NetworkUsage
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        // === LEFT ZONE: Launcher + macOS Traffic Lights + Active Window ===
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignVCenter
            spacing: 8

            // Lucidia Launcher Orb (clean borderless hover pill, lights up when active)
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: root.screenState.launcher ? 2 : 0
                glassHighlight: root.screenState.launcher
                color: root.screenState.launcher ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: root.screenState.launcher ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "apps"
                    color: root.screenState.launcher ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.medium
                    fill: root.screenState.launcher ? 1 : 0
                }

                StateLayer {
                    radius: parent.radius
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => {
                        if (event.button === Qt.RightButton && GlobalConfig.sidebar.enabled) {
                            root.screenState.launcher = false;
                            root.screenState.openQuickTools(4);
                        } else if (event.button === Qt.LeftButton) {
                            root.screenState.launcher = !root.screenState.launcher;
                        }
                    }
                }
            }

            BarDivider {}

            // macOS Traffic-Light Window Controls (visible when an app window is focused)
            Row {
                visible: !!Hypr.activeToplevel
                Layout.alignment: Qt.AlignVCenter
                spacing: 7

                MacCloseButton {
                    buttonSize: 12
                    onClicked: Hypr.dispatch("killactive")
                }

                MacCloseButton {
                    buttonSize: 12
                    baseColor: "#FEBC2E"
                    pressedColor: "#D89E24"
                    glyphColor: "#5C3D00"
                    onClicked: Hypr.dispatch("movetoworkspacesilent special:minimized")
                }

                MacCloseButton {
                    buttonSize: 12
                    baseColor: "#28C840"
                    pressedColor: "#1FA633"
                    glyphColor: "#004D0A"
                    onClicked: Hypr.dispatch("fullscreen 1")
                }

                IconButton {
                    visible: GlobalConfig.sidebar.enabled
                    implicitWidth: 22
                    implicitHeight: 22
                    type: IconButton.Text
                    icon: "view_quilt"
                    font: Tokens.font.icon.small
                    Accessible.name: Tr.tr("Snap layouts")
                    onClicked: root.screenState.openQuickTools(3)
                }

                // COSMIC / Hyprland Always-on-Top Window Pin
                Item {
                    implicitWidth: 20
                    implicitHeight: 20

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "keep"
                        color: Qt.alpha(Colours.palette.m3onSurface, 0.72)
                        fontStyle: Tokens.font.icon.small
                    }

                    StateLayer {
                        radius: 10
                        onClicked: LucidiaState.pinActiveWindow()
                    }
                }
            }

            // macOS Minimized Windows Restore Pill (auto-appears when windows are shrunk via Amber dot!)
            GlassRect {
                id: minPill

                readonly property int minCount: {
                    const ws = Hypr.workspaces.values.find(w => w.name === "special:minimized");
                    return ws ? ws.toplevels.values.length : 0;
                }
                visible: minCount > 0
                implicitWidth: minRow.implicitWidth + 12
                implicitHeight: 24
                radius: 12
                glassLevel: 1
                color: Qt.alpha("#FEBC2E", 0.24)
                border.color: Qt.alpha("#FEBC2E", 0.55)

                Row {
                    id: minRow

                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "layers"
                        color: "#FEBC2E"
                        fontStyle: Tokens.font.icon.small
                        fill: 1
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: minPill.minCount.toString()
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.label.small
                    }
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: Hypr.dispatch("togglespecialworkspace minimized")
                }
            }

            // Active Window Title
            StyledText {
                Layout.fillWidth: true
                Layout.maximumWidth: 260
                Layout.alignment: Qt.AlignVCenter
                text: root.activeTitle
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.large
                elide: Text.ElideRight
            }
        }

        // === CENTER ZONE: Workspaces + Polished Dynamic Island ===
        RowLayout {
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
            spacing: 8

            // Clean Recessed Workspace Switcher
            GlassRect {
                implicitWidth: wsRow.implicitWidth + 8
                implicitHeight: 30
                radius: 11
                glassLevel: 0
                glassHighlight: false
                color: Qt.alpha("#000000", Colours.light ? 0.06 : 0.16)
                border.color: Colours.glass.borderSubtle

                CustomMouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    function onWheel(event: WheelEvent): void {
                        if (event.angleDelta.y > 0)
                            Hypr.dispatch("workspace r-1");
                        else if (event.angleDelta.y < 0)
                            Hypr.dispatch("workspace r+1");
                    }
                }

                Row {
                    id: wsRow

                    anchors.centerIn: parent
                    spacing: 3

                    Repeater {
                        model: root.shownWorkspaces

                        Item {
                            id: wsItem

                            required property int index
                            readonly property int wsId: index + 1
                            readonly property bool isActive: root.activeWsId === wsId
                            readonly property bool isOccupied: Hypr.workspaces.values.some(w => w.id === wsId && w.toplevels.values.length > 0)

                            implicitWidth: isActive ? 34 : 24
                            implicitHeight: 22

                            GlassRect {
                                anchors.fill: parent
                                radius: 11
                                glassLevel: wsItem.isActive ? 2 : 0
                                glassHighlight: false
                                color: wsItem.isActive
                                    ? Colours.palette.m3primary
                                    : wsItem.isOccupied
                                        ? Qt.alpha("#ffffff", Colours.light ? 0.22 : 0.09)
                                        : "transparent"
                                border.width: wsItem.isActive ? 1 : 0
                                border.color: Colours.glass.borderStrong

                                StyledText {
                                    anchors.centerIn: parent
                                    text: wsItem.wsId.toString()
                                    color: wsItem.isActive
                                        ? Colours.palette.m3onPrimary
                                        : wsItem.isOccupied
                                            ? Colours.palette.m3onSurface
                                            : Qt.alpha(Colours.palette.m3onSurface, 0.42)
                                    font: Tokens.font.label.small
                                }

                                StateLayer {
                                    radius: parent.radius
                                    onClicked: Hypr.dispatch(`workspace ${wsItem.wsId}`)
                                }
                            }

                            Behavior on implicitWidth {
                                Anim {
                                    type: Anim.FastSpatial
                                }
                            }
                        }
                    }
                }
            }

            // Unified Polished Liquid Glass Dynamic Island (Recording / HUD / Focus Timer / Media / Clock)
            DynamicIsland {
                screenState: root.screenState
            }

            // Mission Control / Workspace Exposé Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: LucidiaState.workspaceExposeOpen ? 2 : 0
                glassHighlight: LucidiaState.workspaceExposeOpen
                color: LucidiaState.workspaceExposeOpen ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: LucidiaState.workspaceExposeOpen ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "grid_view"
                    color: LucidiaState.workspaceExposeOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                    fill: LucidiaState.workspaceExposeOpen ? 1 : 0
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: LucidiaState.toggleWorkspaceExpose()
                }
            }
        }

        // === RIGHT ZONE: Net Speed + Modes + Audio + Status + Notifications + Power ===
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignVCenter
            spacing: 6

            Item {
                Layout.fillWidth: true
            }

            // Lunaris AOSP Live Network Traffic Speed (clean borderless mono readout)
            Row {
                readonly property bool hasTraffic: (NetworkUsage.downloadSpeed + NetworkUsage.uploadSpeed) > 1024
                visible: hasTraffic
                Layout.alignment: Qt.AlignVCenter
                spacing: 5

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `↓${root.formatSpeed(NetworkUsage.downloadSpeed)}`
                    color: Colours.palette.m3primary
                    font: Tokens.font.mono.small
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `↑${root.formatSpeed(NetworkUsage.uploadSpeed)}`
                    color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                    font: Tokens.font.mono.small
                }
            }

            // Active Mode Badges (Game Mode / DND)
            Row {
                visible: RuntimeState.gameMode || Notifs.quiet
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                MaterialIcon {
                    visible: RuntimeState.gameMode
                    anchors.verticalCenter: parent.verticalCenter
                    text: "sports_esports"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                MaterialIcon {
                    visible: Notifs.quiet
                    anchors.verticalCenter: parent.verticalCenter
                    text: "do_not_disturb_on"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }
            }

            // KDE Plasma-style Compact System Tray Capsule (background apps)
            Row {
                readonly property var trayList: SystemTray.items.values.filter(i => i.status !== Status.Passive)
                visible: trayList.length > 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Repeater {
                    model: parent.trayList

                    Item {
                        id: tItem

                        required property SystemTrayItem modelData
                        implicitWidth: 20
                        implicitHeight: 20

                        Image {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: tItem.modelData.icon
                            asynchronous: true
                            smooth: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: e => {
                                if (e.button === Qt.RightButton)
                                    tItem.modelData.secondaryActivate();
                                else
                                    tItem.modelData.activate();
                            }
                        }
                    }
                }
            }

            // Audio Pill (left-click: Per-App Mixer, middle-click: Mute, right-click: Cycle Output, scroll: Volume)
            Item {
                implicitWidth: audioRow.implicitWidth + 14
                implicitHeight: 30

                Row {
                    id: audioRow

                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                        color: LucidiaState.audioMixerOpen ? Colours.palette.m3primary : Audio.muted ? Qt.alpha(Colours.palette.m3onSurface, 0.42) : Colours.palette.m3onSurface
                        fontStyle: Tokens.font.icon.small
                        fill: 1
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Math.round(Audio.volume * 100)}%`
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.label.small
                    }
                }

                StateLayer {
                    radius: 11
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: e => {
                        if (e.button === Qt.RightButton) {
                            Audio.cycleNextAudioOutput();
                        } else if (e.button === Qt.MiddleButton && Audio.sink?.audio) {
                            Audio.sink.audio.muted = !Audio.sink.audio.muted;
                        } else {
                            LucidiaState.toggleAudioMixer();
                        }
                    }
                }

                CustomMouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    function onWheel(event: WheelEvent): void {
                        if (event.angleDelta.y > 0)
                            Audio.incrementVolume();
                        else if (event.angleDelta.y < 0)
                            Audio.decrementVolume();
                    }
                }
            }

            BarDivider {}

            // System Status Group (Network + Bluetooth + Battery — click opens Control Center)
            Item {
                implicitWidth: statusRow.implicitWidth + 14
                implicitHeight: 30

                Row {
                    id: statusRow

                    anchors.centerIn: parent
                    spacing: 7

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Nmcli.activeEthernet ? "cable" : Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi_off"
                        color: Colours.palette.m3onSurface
                        fontStyle: Tokens.font.icon.small
                    }

                    // 1-Click Bluetooth Quick-Connect Trigger
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: btStatus.implicitWidth + 4
                        implicitHeight: 24

                        BluetoothStatus {
                            id: btStatus

                            anchors.centerIn: parent
                            colour: LucidiaState.bluetoothSheetOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            z: 10
                            cursorShape: Qt.PointingHandCursor
                            onClicked: LucidiaState.toggleBluetooth()
                        }
                    }

                    BatteryStatus {
                        anchors.verticalCenter: parent.verticalCenter
                        colour: Colours.palette.m3onSurface
                    }
                }

                StateLayer {
                    radius: 11
                    onClicked: root.screenState.dashboard = !root.screenState.dashboard
                }
            }

            BarDivider {}

            // Noctalia Emoji & Symbols Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: LucidiaState.emojiPickerOpen ? 2 : 0
                glassHighlight: LucidiaState.emojiPickerOpen
                color: LucidiaState.emojiPickerOpen ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: LucidiaState.emojiPickerOpen ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "mood"
                    color: LucidiaState.emojiPickerOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: LucidiaState.toggleEmojiPicker()
                }
            }

            // Liquid Glass Scratchpad Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: LucidiaState.scratchpadOpen ? 2 : 0
                glassHighlight: LucidiaState.scratchpadOpen
                color: LucidiaState.scratchpadOpen ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: LucidiaState.scratchpadOpen ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "edit_note"
                    color: LucidiaState.scratchpadOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: LucidiaState.toggleScratchpad()
                }
            }

            // Liquid Glass Clipboard Manager Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: LucidiaState.clipboardOpen ? 2 : 0
                glassHighlight: LucidiaState.clipboardOpen
                color: LucidiaState.clipboardOpen ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: LucidiaState.clipboardOpen ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "content_paste"
                    color: LucidiaState.clipboardOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: LucidiaState.toggleClipboard()
                }
            }

            // Live Glass Studio Tuner Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: LucidiaState.glassStudioOpen ? 2 : 0
                glassHighlight: LucidiaState.glassStudioOpen
                color: LucidiaState.glassStudioOpen ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: LucidiaState.glassStudioOpen ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "auto_awesome"
                    color: LucidiaState.glassStudioOpen ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                    fill: LucidiaState.glassStudioOpen ? 1 : 0
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: LucidiaState.toggleGlassStudio()
                }
            }

            // Notification Sidebar Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: root.screenState.sidebar ? 2 : 0
                glassHighlight: root.screenState.sidebar
                color: root.screenState.sidebar ? Qt.alpha(Colours.palette.m3primary, 0.35) : "transparent"
                border.width: root.screenState.sidebar ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: Notifs.list.length > 0 ? "notifications_active" : "notifications"
                    color: root.screenState.sidebar ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                    fill: root.screenState.sidebar || Notifs.list.length > 0 ? 1 : 0
                }

                Rectangle {
                    visible: Notifs.list.length > 0
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 5
                    width: 6
                    height: 6
                    radius: 3
                    color: Colours.palette.m3primary
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: {
                        const screen = root.screenState;
                        const wasShowingNotifications = screen.sidebar && screen.sidebarPage === 0;
                        screen.sidebarPage = 0;
                        screen.sidebar = !wasShowingNotifications;
                    }
                }
            }

            // Power / Session Trigger
            GlassRect {
                implicitWidth: 30
                implicitHeight: 30
                radius: 11
                glassLevel: root.screenState.session ? 2 : 0
                glassHighlight: root.screenState.session
                color: root.screenState.session ? Qt.alpha(Colours.palette.m3error, 0.48) : "transparent"
                border.width: root.screenState.session ? 1 : 0

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "power_settings_new"
                    color: root.screenState.session ? "#ffffff" : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: root.screenState.session = !root.screenState.session
                }
            }
            IconButton {
                implicitWidth: 22
                implicitHeight: 28
                icon: "desktop_windows"
                font: Tokens.font.icon.small
                type: root.screenState.desktopShown ? IconButton.Tonal : IconButton.Text
                Accessible.name: root.screenState.desktopShown ? Tr.tr("Return to workspace") : Tr.tr("Show desktop")
                onClicked: root.screenState.toggleDesktop()
            }
        }
    }

    component BarDivider: Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 1
        implicitHeight: 14
        color: Colours.glass.borderSubtle
    }
}
