pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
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

    required property ScreenState screenState

    property bool outputsExpanded

    readonly property var display: Brightness.getMonitorForScreen(screenState.modelData)
    readonly property var audioOutputs: Audio.sinks.map(sink => ({
        node: sink,
        name: sink.description || sink.name
    }))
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

    spacing: Tokens.spacing.medium

    GlassRect {
        Layout.fillWidth: true
        implicitHeight: deviceControls.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.large
        glassLevel: 1
        color: Colours.palette.m3surfaceContainer

        GridLayout {
            id: deviceControls

            anchors.fill: parent
            anchors.margins: Tokens.padding.medium
            columns: 2
            uniformCellWidths: true
            rowSpacing: Tokens.spacing.small
            columnSpacing: Tokens.spacing.medium

            QsSlider {
                Layout.fillWidth: true
                title: Tr.tr("Volume")
                icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                iconActionAvailable: !!Audio.sink?.audio
                iconActionName: Audio.muted ? Tr.tr("Unmute output") : Tr.tr("Mute output")
                value: Math.min(1, Audio.volume)
                label: `${Math.round(Audio.volume * 100)}%`
                enabled: !!Audio.sink?.audio
                onMoved: v => Audio.setVolume(v)
                onIconClicked: {
                    if (Audio.sink?.audio)
                        Audio.sink.audio.muted = !Audio.sink.audio.muted;
                }
            }

            QsSlider {
                Layout.fillWidth: true
                visible: !!root.display
                title: Tr.tr("Brightness")
                icon: "brightness_6"
                value: Number.isFinite(root.display?.brightness) ? root.display.brightness : 0
                label: `${Math.round(value * 100)}%`
                onMoved: v => root.display?.setBrightness(v)
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                Layout.topMargin: Tokens.spacing.extraSmall
                visible: root.audioOutputs.length > 0
                implicitHeight: 1
                color: Colours.glass.borderSubtle
            }

            GlassRect {
                id: outputRow

                Layout.fillWidth: true
                Layout.columnSpan: 2
                visible: root.audioOutputs.length > 0 || !!Audio.sink
                implicitHeight: 40
                radius: Tokens.rounding.small
                color: "transparent"
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: "speaker"
                        color: Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Audio.sink?.description || Audio.sink?.name || Tr.tr("Audio output")
                        elide: Text.ElideRight
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }

                    IconButton {
                        icon: root.outputsExpanded ? "expand_less" : "expand_more"
                        type: IconButton.Text
                        disabled: root.audioOutputs.length === 0
                        Accessible.name: Tr.tr("Choose audio output")
                        onClicked: root.outputsExpanded = !root.outputsExpanded
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                visible: root.outputsExpanded && root.audioOutputs.length > 0
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: root.outputsExpanded ? root.audioOutputs : []

                    IconTextButton {
                        required property var modelData

                        Layout.fillWidth: true
                        label.elide: Text.ElideRight
                        label.Layout.maximumWidth: Math.max(0, width - 56)
                        icon: modelData.node === Audio.sink ? "check" : "speaker"
                        text: modelData.name
                        type: modelData.node === Audio.sink ? IconTextButton.Tonal : IconTextButton.Text
                        onClicked: {
                            Audio.setAudioSink(modelData.node);
                            root.outputsExpanded = false;
                        }
                    }
                }
            }
        }
    }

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

    GlassRect {
        Layout.fillWidth: true
        implicitHeight: focusControls.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.large
        glassLevel: 1

        ColumnLayout {
            id: focusControls

            anchors.fill: parent
            anchors.margins: Tokens.padding.medium
            spacing: Tokens.spacing.small

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: LucidiaState.stopwatchMode ? Tr.tr("Stopwatch") : Tr.tr("Quiet focus")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.label.large
                }

                StyledText {
                    visible: LucidiaState.focusVisible
                    text: LucidiaState.formatTimer(LucidiaState.focusRemainingSeconds)
                    color: Colours.palette.m3primary
                    font: Tokens.font.mono.small
                }

                IconButton {
                    visible: LucidiaState.focusVisible && (LucidiaState.stopwatchMode || LucidiaState.focusRemainingSeconds > 0)
                    icon: LucidiaState.focusRunning ? "pause" : "play_arrow"
                    type: IconButton.Text
                    Accessible.name: LucidiaState.focusRunning ? Tr.tr("Pause timer") : Tr.tr("Resume timer")
                    onClicked: LucidiaState.toggleFocusPause()
                }

                IconButton {
                    visible: LucidiaState.focusVisible
                    icon: "stop"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("End timer")
                    onClicked: LucidiaState.stopFocus()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small
                visible: !LucidiaState.focusVisible

                Repeater {
                    model: [15, 25, 50]

                    UtilPill {
                        required property int modelData

                        Layout.fillWidth: true
                        icon: "timer"
                        label: Tr.tr("%1 min").arg(modelData)
                        active: false
                        onClicked: LucidiaState.startQuietFocus(modelData)
                    }
                }
            }
        }
    }

    IconTextButton {
        Layout.fillWidth: true
        icon: root.screenState.desktopToolsExpanded ? "expand_less" : "expand_more"
        text: Tr.tr("Desktop tools")
        type: IconTextButton.Text
        onClicked: root.screenState.desktopToolsExpanded = !root.screenState.desktopToolsExpanded
    }

    // === AxionAOSP + DescartesOS Utility & Live Liquid Glass Preset Strip ===
    RowLayout {
        visible: root.screenState.desktopToolsExpanded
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
        visible: root.screenState.desktopToolsExpanded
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
        visible: root.screenState.desktopToolsExpanded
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
        radius: Tokens.rounding.medium
        glassLevel: active ? 2 : 1
        color: active ? Qt.alpha(accentColor, 0.18) : Colours.palette.m3surfaceContainerHigh
        glassHighlight: false
        border.width: 0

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
        color: active ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainer
        glassHighlight: false
        border.width: 0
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

            MaterialIcon {
                Layout.preferredWidth: 26
                horizontalAlignment: Text.AlignHCenter
                text: tile.icon
                color: tile.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                fill: tile.active ? 1 : 0
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: tile.title
                    color: tile.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                    font: Tokens.font.label.large
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: tile.subtitle
                    color: tile.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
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

    component QsSlider: ColumnLayout {
        id: slider

        required property string title
        required property string icon
        required property real value
        required property string label
        property bool iconActionAvailable
        property string iconActionName

        signal moved(v: real)
        signal iconClicked

        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true

            IconButton {
                visible: slider.iconActionAvailable
                type: IconButton.Text
                icon: slider.icon
                Accessible.name: slider.iconActionName
                onClicked: slider.iconClicked()
            }

            MaterialIcon {
                visible: !slider.iconActionAvailable
                text: slider.icon
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
            }

            StyledText {
                Layout.fillWidth: true
                text: slider.title
                font: Tokens.font.label.large
            }

            StyledText {
                text: slider.label
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.mono.small
            }
        }

        Controls.Slider {
            id: track

            Layout.fillWidth: true
            implicitHeight: 28
            from: 0
            to: 1
            stepSize: 0.01
            value: slider.value
            Accessible.name: slider.title
            onMoved: slider.moved(value)

            background: Rectangle {
                x: track.leftPadding
                y: track.height / 2 - height / 2
                width: track.availableWidth
                height: 4
                radius: height / 2
                color: Colours.palette.m3surfaceContainerHighest

                Rectangle {
                    width: track.visualPosition * parent.width
                    height: parent.height
                    radius: height / 2
                    color: Colours.palette.m3primary
                }
            }

            handle: Rectangle {
                implicitWidth: 13
                implicitHeight: 13
                x: track.leftPadding + track.visualPosition * (track.availableWidth - width)
                y: track.height / 2 - height / 2
                radius: width / 2
                color: Colours.palette.m3primary
                border.width: track.activeFocus ? 2 : 0
                border.color: Colours.palette.m3onPrimary
            }
        }
    }
}
