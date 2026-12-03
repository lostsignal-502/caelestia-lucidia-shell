import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.bar as Bar
import qs.modules.dashboard as Dashboard
import qs.modules.launcher as Launcher
import qs.modules.notifications as Notifications
import qs.modules.osd as Osd
import qs.modules.session as Session
import qs.modules.sidebar as Sidebar
import qs.modules.utilities as Utilities
import qs.modules.bar.popouts as BarPopouts
import qs.modules.utilities.toasts as Toasts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property Bar.BarWrapper bar
    required property real borderThickness

    readonly property alias osd: osd
    readonly property alias osdWrapper: osdWrapper
    readonly property alias notifications: notifications
    readonly property alias session: session
    readonly property alias sessionWrapper: sessionWrapper
    readonly property alias launcher: launcher
    readonly property alias dashboard: dashboard
    readonly property alias popouts: popoutsWrapper.content
    readonly property alias popoutsWrapper: popoutsWrapper
    readonly property alias utilities: utilities
    readonly property alias toasts: toasts
    readonly property alias sidebar: sidebar
    readonly property alias glassStudio: glassStudio
    readonly property alias workspaceExpose: workspaceExpose
    readonly property alias clipboardSheet: clipboardSheet
    readonly property alias scratchpadSheet: scratchpadSheet
    readonly property alias emojiPickerSheet: emojiPickerSheet
    readonly property alias audioMixerSheet: audioMixerSheet
    readonly property alias bluetoothSheet: bluetoothSheet

    anchors.fill: parent
    anchors.topMargin: !LucidiaState.barAtBottom && bar.visible ? (bar.topMargin + bar.barHeight + 10) : 12
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.bottomMargin: LucidiaState.barAtBottom && bar.visible ? (bar.topMargin + bar.barHeight + 10) : 16

    Item {
        id: osdWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: sessionWrapper.anchors.rightMargin + session.width * (1 - session.offsetScale) + (session.visible ? 12 : 0)
        clip: sidebar.visible || session.visible

        implicitWidth: osd.implicitWidth * (1 - osd.offsetScale)
        implicitHeight: osd.implicitHeight

        Osd.Wrapper {
            id: osd

            screen: root.screen
            screenState: root.screenState
            sidebarOrSessionVisible: sidebar.visible || session.visible

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }
    }

    Notifications.Wrapper {
        id: notifications

        screenState: root.screenState
        sidebarPanel: sidebar
        osdPanel: osdWrapper
        sessionPanel: sessionWrapper
        utilitiesPanel: utilities

        anchors.top: parent.top
        anchors.right: parent.right
    }

    Item {
        id: sessionWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: sidebar.visible ? (sidebar.width * (1 - sidebar.offsetScale) + 12) : 0
        clip: sidebar.visible

        implicitWidth: session.implicitWidth * (1 - session.offsetScale)
        implicitHeight: session.implicitHeight

        Session.Wrapper {
            id: session

            screenState: root.screenState
            sidebarVisible: sidebar.visible

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }
    }

    // Floating Centered Spotlight-style Liquid Glass Command Palette
    Launcher.Wrapper {
        id: launcher

        screen: root.screen
        screenState: root.screenState
        panels: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(24, (parent.height - Math.min(parent.height * 0.72, 560)) * 0.28)
    }

    // Floating Control Center / Dashboard directly below the Top Bar
    Dashboard.Wrapper {
        id: dashboard

        screenState: root.screenState

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
    }

    BarPopouts.ClipWrapper {
        id: popoutsWrapper

        screen: root.screen
        borderThickness: 0
    }

    Utilities.Wrapper {
        id: utilities

        screenState: root.screenState
        sidebar: sidebar
        popouts: popoutsWrapper.content

        anchors.bottom: parent.bottom
        anchors.right: parent.right
    }

    Toasts.Toasts {
        id: toasts

        anchors.bottom: sidebar.visible ? parent.bottom : utilities.top
        anchors.right: sidebar.left
        anchors.margins: Tokens.padding.medium
    }

    // Floating Right-Side Liquid Glass Notification Sidebar
    Sidebar.Wrapper {
        id: sidebar

        screenState: root.screenState

        anchors.top: notifications.bottom
        anchors.bottom: utilities.top
        anchors.right: parent.right
        anchors.topMargin: -notifications.anchors.topMargin
    }

    // Floating Live Glass Studio Tuner (top-right below Top Bar)
    Loader {
        id: glassStudio

        active: LucidiaState.glassStudioOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: GlassStudio {}
    }

    // Floating Mission Control / Workspace Exposé Strip (top-center below Top Bar)
    Loader {
        id: workspaceExpose

        active: LucidiaState.workspaceExposeOpen
        visible: active
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        sourceComponent: WorkspaceExpose {}
    }

    // Floating Liquid Glass Clipboard Manager (top-right below Top Bar)
    Loader {
        id: clipboardSheet

        active: LucidiaState.clipboardOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: ClipboardSheet {}
    }

    // Floating Liquid Glass Scratchpad / Sticky Notes (top-right below Top Bar)
    Loader {
        id: scratchpadSheet

        active: LucidiaState.scratchpadOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: ScratchpadSheet {}
    }

    // Noctalia Liquid Glass Emoji & Symbols Picker
    Loader {
        id: emojiPickerSheet

        active: LucidiaState.emojiPickerOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: EmojiPickerSheet {}
    }

    // KDE Plasma Per-App Audio Mixer Sheet
    Loader {
        id: audioMixerSheet

        active: LucidiaState.audioMixerOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: AudioMixerSheet {}
    }

    // GNOME / macOS 1-Click Bluetooth Quick-Connect Sheet
    Loader {
        id: bluetoothSheet

        active: LucidiaState.bluetoothSheetOpen
        visible: active
        anchors.top: parent.top
        anchors.right: parent.right
        sourceComponent: BluetoothSheet {}
    }
}
