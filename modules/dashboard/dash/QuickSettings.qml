pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.State
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    readonly property var primaryMonitor: Brightness.monitors.length > 0 ? Brightness.monitors[0] : null
    readonly property string powerProfileLabel: {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver:
            return Tr.tr("Power Saver");
        case PowerProfile.Performance:
            return Tr.tr("Performance");
        default:
            return Tr.tr("Balanced");
        }
    }

    function cyclePowerProfile(): void {
        if (PowerProfiles.profile === PowerProfile.PowerSaver)
            PowerProfiles.profile = PowerProfile.Balanced;
        else if (PowerProfiles.profile === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile)
            PowerProfiles.profile = PowerProfile.Performance;
        else
            PowerProfiles.profile = PowerProfile.PowerSaver;
    }

    spacing: Tokens.spacing.small

    StyledText {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.extraSmall
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.label.large
        text: Tr.tr("Quick settings")
    }

    // === Row 1: Lunaris + LineageOS Modular Quick Settings (Wi-Fi, Caffeine, Power Profile) ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        QsTile {
            Layout.fillWidth: true
            icon: Nmcli.activeEthernet ? "cable" : Nmcli.wifiEnabled ? (Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi") : "wifi_off"
            title: Nmcli.activeEthernet ? Tr.tr("Ethernet") : Tr.tr("Wi-Fi")
            subtitle: Nmcli.activeEthernet ? Tr.tr("Connected") : Nmcli.active ? Nmcli.active.ssid : (Nmcli.wifiEnabled ? Tr.tr("Disconnected") : Tr.tr("Off"))
            active: Nmcli.wifiEnabled || !!Nmcli.activeEthernet
            onClicked: Quickshell.execDetached(["nmcli", "radio", "wifi", Nmcli.wifiEnabled ? "off" : "on"])
        }

        // LineageOS Classic: Caffeine (Wayland IdleInhibitor)
        QsTile {
            Layout.fillWidth: true
            icon: "local_cafe"
            title: Tr.tr("Caffeine")
            subtitle: RuntimeState.inhibitIdle ? Tr.tr("Staying Awake") : Tr.tr("Auto Sleep")
            active: RuntimeState.inhibitIdle
            onClicked: RuntimeState.inhibitIdle = !RuntimeState.inhibitIdle
        }

        // LineageOS Classic: System Power / Performance Profile
        QsTile {
            Layout.fillWidth: true
            icon: PowerProfiles.profile === PowerProfile.PowerSaver ? "eco" : PowerProfiles.profile === PowerProfile.Performance ? "bolt" : "balance"
            title: Tr.tr("Profile")
            subtitle: root.powerProfileLabel
            active: PowerProfiles.profile !== PowerProfile.Balanced
            onClicked: root.cyclePowerProfile()
        }
    }

    // === Row 2: DND, Game Mode, Light/Dark Glass ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        QsTile {
            Layout.fillWidth: true
            icon: Notifs.quiet ? "do_not_disturb_on" : "notifications_active"
            title: Tr.tr("Silent")
            subtitle: PersistentState.doNotDisturb ? Tr.tr("DND On") : Notifs.focusQuiet ? Tr.tr("Focus") : Notifs.timedQuiet ? Tr.tr("Paused") : Tr.tr("Alerts On")
            active: Notifs.quiet
            onClicked: PersistentState.doNotDisturb = !PersistentState.doNotDisturb
        }

        QsTile {
            Layout.fillWidth: true
            icon: "sports_esports"
            title: Tr.tr("Gaming")
            subtitle: RuntimeState.gameMode ? Tr.tr("Boosted") : Tr.tr("Normal")
            active: RuntimeState.gameMode
            onClicked: RuntimeState.gameMode = !RuntimeState.gameMode
        }

        QsTile {
            Layout.fillWidth: true
            icon: Colours.light ? "light_mode" : "dark_mode"
            title: Tr.tr("Theme")
            subtitle: Colours.light ? Tr.tr("Light Glass") : Tr.tr("Dark Glass")
            active: Colours.light
            onClicked: Colours.setMode(Colours.light ? "dark" : "light")
        }
    }

    // === Lunaris / iOS Control Center Liquid Glass Sliders (Volume + Brightness) ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        QsSlider {
            Layout.fillWidth: true
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            value: Math.min(1, Audio.volume)
            label: `${Math.round(Audio.volume * 100)}%`
            onMoved: v => Audio.setVolume(v)
            onIconClicked: {
                if (Audio.sink?.audio)
                    Audio.sink.audio.muted = !Audio.sink.audio.muted;
            }
        }

        QsSlider {
            Layout.fillWidth: true
            visible: !!root.primaryMonitor
            icon: "brightness_6"
            value: root.primaryMonitor?.brightness ?? 0.5
            label: `${Math.round((root.primaryMonitor?.brightness ?? 0.5) * 100)}%`
            onMoved: v => root.primaryMonitor?.setBrightness(v)
        }
    }

    StyledText {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.extraSmall
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.label.large
        text: Tr.tr("Quiet focus")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        Repeater {
            model: [15, 25, 50]

            UtilPill {
                required property int modelData

                Layout.fillWidth: true
                icon: "timer"
                label: Tr.tr("%1 min").arg(modelData)
                active: Notifs.focusQuiet && LucidiaState.focusTotalSeconds === modelData * 60
                onClicked: LucidiaState.startQuietFocus(modelData)
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.extraSmall
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.label.large
        text: Tr.tr("Desktop tools")
    }

    // === AxionAOSP + DescartesOS Utility & Live Liquid Glass Preset Strip ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        // AxionAOSP Quick Region Screenshot
        UtilPill {
            Layout.fillWidth: true
            icon: "screenshot_region"
            label: Tr.tr("Screenshot")
            active: false
            onClicked: Quickshell.execDetached(["caelestia", "screenshot"])
        }

        // Screen Recorder (lights up Dynamic Island REC pill!)
        UtilPill {
            Layout.fillWidth: true
            icon: Recorder.running ? "stop_circle" : "screen_record"
            label: Recorder.running ? Tr.tr("Stop Rec") : Tr.tr("Record")
            active: Recorder.running
            accentColor: "#FF453A"
            onClicked: Recorder.running ? Recorder.stop() : Recorder.start()
        }

        // Pomodoro Focus Timer (launches Live Activity in Dynamic Island!)
        UtilPill {
            Layout.fillWidth: true
            icon: "timer"
            label: LucidiaState.focusVisible ? LucidiaState.formatTimer(LucidiaState.focusRemainingSeconds) : Tr.tr("Focus 25m")
            active: LucidiaState.focusVisible
            accentColor: "#FEBC2E"
            onClicked: LucidiaState.focusVisible ? LucidiaState.stopFocus() : LucidiaState.startFocus(25)
        }

        // Open Live Glass Studio Tuner
        UtilPill {
            Layout.fillWidth: true
            icon: "auto_awesome"
            label: Tr.tr("Glass Studio")
            active: LucidiaState.glassStudioOpen
            onClicked: LucidiaState.toggleGlassStudio()
        }
    }

    // === Power Tools Row (Color Picker, Wallpaper Shuffle, Translucent Glass Windows, Stopwatch) ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        UtilPill {
            Layout.fillWidth: true
            icon: "colorize"
            label: Tr.tr("Pick Color")
            active: false
            onClicked: LucidiaState.pickColor()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "wallpaper"
            label: Tr.tr("Next Wall")
            active: false
            onClicked: Wallpapers.setRandom()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "layers"
            label: Tr.tr("Glass Apps")
            active: LucidiaState.glassWindowsEnabled
            onClicked: LucidiaState.toggleGlassWindows()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "pace"
            label: LucidiaState.stopwatchMode && LucidiaState.focusVisible ? LucidiaState.formatTimer(LucidiaState.focusRemainingSeconds) : Tr.tr("Stopwatch")
            active: LucidiaState.stopwatchMode && LucidiaState.focusVisible
            accentColor: "#30D158"
            onClicked: LucidiaState.stopwatchMode && LucidiaState.focusVisible ? LucidiaState.stopFocus() : LucidiaState.startStopwatch()
        }
    }

    // === COSMIC / Noctalia Row (Hyprland Layout, Window Gaps, Emoji Picker, Desktop Widgets) ===
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        UtilPill {
            Layout.fillWidth: true
            icon: "view_quilt"
            label: LucidiaState.hyprLayout === "master" ? Tr.tr("Master") : Tr.tr("Dwindle")
            active: LucidiaState.hyprLayout === "master"
            onClicked: LucidiaState.toggleHyprLayout()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "space_bar"
            label: LucidiaState.hyprGapPreset === 0 ? Tr.tr("Gaps: Tight") : LucidiaState.hyprGapPreset === 1 ? Tr.tr("Gaps: Normal") : Tr.tr("Gaps: Airy")
            active: LucidiaState.hyprGapPreset !== 1
            onClicked: LucidiaState.cycleHyprGaps()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "mood"
            label: Tr.tr("Emoji")
            active: LucidiaState.emojiPickerOpen
            onClicked: LucidiaState.toggleEmojiPicker()
        }

        UtilPill {
            Layout.fillWidth: true
            icon: "widgets"
            label: Tr.tr("Widgets")
            active: LucidiaState.desktopWidgetsEnabled
            onClicked: LucidiaState.desktopWidgetsEnabled = !LucidiaState.desktopWidgetsEnabled
        }
    }

    component UtilPill: GlassRect {
        id: upill

        required property string icon
        required property string label
        required property bool active
        property color accentColor: Colours.palette.m3primary

        signal clicked

        implicitHeight: 34
        radius: Tokens.rounding.full
        glassLevel: active ? 2 : 1
        color: active ? Qt.alpha(accentColor, 0.32) : Colours.glass.cardSurface
        border.color: active ? Qt.alpha(accentColor, 0.65) : Colours.glass.borderSubtle

        Row {
            anchors.centerIn: parent
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: upill.icon
                color: upill.active ? upill.accentColor : Colours.palette.m3onSurface
                fontStyle: Tokens.font.icon.small
                fill: upill.active ? 1 : 0
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: upill.label
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.medium
            }
        }

        StateLayer {
            radius: parent.radius
            onClicked: upill.clicked()
        }
    }

    component QsTile: GlassRect {
        id: tile

        required property string icon
        required property string title
        required property string subtitle
        required property bool active

        signal clicked

        implicitHeight: 56
        radius: Tokens.rounding.large
        glassLevel: active ? 2 : 1
        color: active ? Qt.alpha(Colours.palette.m3primary, 0.34) : Colours.glass.cardSurface
        border.color: active ? Colours.glass.borderStrong : Colours.glass.borderSubtle
        scale: tileState.pressed ? 0.96 : 1.0

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.small

            GlassRect {
                implicitWidth: 34
                implicitHeight: 34
                radius: Tokens.rounding.full
                glassLevel: tile.active ? 2 : 0
                color: tile.active ? Qt.alpha(Colours.palette.m3primary, 0.85) : Qt.alpha("#ffffff", Colours.light ? 0.22 : 0.08)

                MaterialIcon {
                    anchors.centerIn: parent
                    text: tile.icon
                    color: tile.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.medium
                    fill: tile.active ? 1 : 0
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: tile.title
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.label.large
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: tile.subtitle
                    color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }
        }

        StateLayer {
            id: tileState

            radius: parent.radius
            onClicked: tile.clicked()
        }
    }

    component QsSlider: GlassRect {
        id: slider

        required property string icon
        required property real value
        required property string label

        signal moved(v: real)
        signal iconClicked

        implicitHeight: 36
        radius: Tokens.rounding.full
        glassLevel: 0
        glassHighlight: false
        clip: true

        // Glowing Liquid Glass Fill Capsule
        GlassRect {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, slider.value)))
            radius: Tokens.rounding.full
            glassLevel: 2
            color: Qt.alpha(Colours.palette.m3primary, 0.52)
            border.color: Colours.glass.borderStrong

            Behavior on width {
                enabled: !dragArea.pressed
                Anim {
                    type: Anim.FastSpatial
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            z: 2

            MaterialIcon {
                text: slider.icon
                color: Colours.palette.m3onSurface
                fontStyle: Tokens.font.icon.small
                fill: 1
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: slider.label
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.small
            }
        }

        CustomMouseArea {
            id: dragArea

            anchors.fill: parent
            z: 3
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            function applyX(mx: real): void {
                const v = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                slider.moved(v);
            }

            onPressed: e => {
                if (e.x < 34)
                    slider.iconClicked();
                else
                    applyX(e.x);
            }
            onPositionChanged: e => {
                if (pressed)
                    applyX(e.x);
            }
            function onWheel(e: WheelEvent): void {
                const step = e.angleDelta.y > 0 ? 0.05 : -0.05;
                slider.moved(Math.max(0, Math.min(1, slider.value + step)));
            }
        }
    }
}
