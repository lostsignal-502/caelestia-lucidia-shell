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

GlassRect {
    id: root

    required property ScreenState screenState

    readonly property bool isRecording: Recorder.running
    readonly property bool showNotif: notifVisible && !isRecording
    readonly property bool showHud: hudVisible && !isRecording && !showNotif
    readonly property bool showFocus: LucidiaState.focusVisible && !isRecording && !showNotif && !showHud
    readonly property bool hasMedia: !!Players.active && (Players.active.trackTitle?.length ?? 0) > 0
    readonly property bool showMedia: hasMedia && !collapsed && !isRecording && !showNotif && !showHud && !showFocus
    readonly property bool isPlaying: Players.active?.isPlaying ?? false
    readonly property bool expanded: hoverArea.containsMouse && (showMedia || isRecording || showFocus || showNotif)

    // Live Notification Banner state inside Dynamic Island
    property bool notifVisible: false
    property int lastNotifCount: 0
    property string notifTitle: ""
    property string notifBody: ""

    Timer {
        id: notifBannerTimer
        interval: 4000
        onTriggered: root.notifVisible = false
    }

    Connections {
        target: Notifs
        function onListChanged(): void {
            const count = Notifs.list.length;
            if (root.hudReady && count > root.lastNotifCount && !PersistentState.doNotDisturb) {
                const latest = Notifs.list[0];
                if (latest) {
                    root.notifTitle = latest.summary || latest.appName || "Notification";
                    root.notifBody = latest.body || "";
                    root.notifVisible = true;
                    notifBannerTimer.restart();
                }
            }
            root.lastNotifCount = count;
        }
    }
    property bool collapsed: false
    readonly property string artUrl: hasMedia ? Players.getArtUrl(Players.active) : ""
    readonly property real progress: {
        const p = Players.active;
        return p?.length ? Math.max(0, Math.min(1, (p.position % p.length) / p.length)) : 0;
    }

    // Inline Volume / Brightness HUD state
    property bool hudVisible: false
    property bool hudReady: false
    property string hudIcon: "volume_up"
    property real hudValue: 0
    property string hudLabel: ""

    function triggerHud(icon: string, val: real, lbl: string): void {
        if (!hudReady)
            return;
        hudIcon = icon;
        hudValue = Math.max(0, Math.min(1, val));
        hudLabel = lbl;
        hudVisible = true;
        hudTimer.restart();
    }

    Component.onCompleted: hudInitTimer.start()

    Timer {
        id: hudInitTimer
        interval: 1200
        onTriggered: root.hudReady = true
    }

    Timer {
        id: hudTimer
        interval: 1600
        onTriggered: root.hudVisible = false
    }

    Connections {
        target: Audio
        function onVolumeChanged(): void {
            root.triggerHud(Icons.getVolumeIcon(Audio.volume, Audio.muted), Audio.volume, `${Math.round(Audio.volume * 100)}%`);
        }
        function onMutedChanged(): void {
            root.triggerHud(Icons.getVolumeIcon(Audio.volume, Audio.muted), Audio.muted ? 0 : Audio.volume, Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`);
        }
    }

    Connections {
        target: Brightness.monitors.length > 0 ? Brightness.monitors[0] : null
        function onBrightnessChanged(): void {
            const mon = Brightness.monitors[0];
            if (mon)
                root.triggerHud("brightness_6", mon.brightness, `${Math.round(mon.brightness * 100)}%`);
        }
    }

    // iOS-style Charging / Low-Battery Live Activity inside Dynamic Island
    Connections {
        target: UPower.displayDevice
        function onStateChanged(): void {
            const st = UPower.displayDevice.state;
            const pct = UPower.displayDevice.percentage;
            if (st === UPowerDeviceState.Charging || st === UPowerDeviceState.FullyCharged)
                root.triggerHud("bolt", pct, `Charging ${Math.round(pct * 100)}%`);
            else if (st === UPowerDeviceState.Discharging && pct <= 0.15)
                root.triggerHud("battery_alert", pct, `Low ${Math.round(pct * 100)}%`);
        }
    }

    function formatElapsed(sec: real): string {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return `${m < 10 ? "0" : ""}${m}:${r < 10 ? "0" : ""}${r}`;
    }

    implicitHeight: 30
    implicitWidth: {
        if (isRecording)
            return recRow.implicitWidth + Tokens.padding.large * 1.4;
        if (showNotif)
            return Math.min(360, Math.max(220, notifRow.implicitWidth + Tokens.padding.large * 1.6));
        if (showHud)
            return 220;
        if (showFocus)
            return focusRow.implicitWidth + Tokens.padding.large * 1.5;
        if (showMedia)
            return Math.min(expanded ? 370 : 230, mediaRow.implicitWidth + Tokens.padding.medium * 1.6);
        return clockRow.implicitWidth + Tokens.padding.large * 1.5;
    }

    radius: Tokens.rounding.full
    glassLevel: isRecording || root.screenState.dashboard || expanded ? 2 : 1
    color: {
        if (isRecording)
            return Qt.alpha("#FF3B30", 0.34);
        if (root.screenState.dashboard)
            return Qt.alpha(Colours.palette.m3primary, 0.28);
        return expanded ? Colours.glass.surfaceElevated : Colours.glass.cardSurface;
    }
    border.color: isRecording ? Qt.alpha("#FF5F57", 0.72) : expanded ? Colours.glass.borderStrong : Colours.glass.border
    clip: true

    Behavior on implicitWidth {
        Anim {
            type: Anim.FastSpatial
        }
    }

    Timer {
        running: root.isPlaying
        interval: 1000
        repeat: true
        onTriggered: Players.active?.positionChanged()
    }

    // Subtle live playback progress hairline along bottom edge of Dynamic Island
    Rectangle {
        visible: root.showMedia && !root.isRecording && root.progress > 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        height: 2
        width: parent.width * root.progress
        color: Qt.alpha(Colours.palette.m3primary, 0.85)
        z: 5

        Behavior on width {
            Anim {
                type: Anim.StandardLarge
            }
        }
    }

    // === STATE 1: LineageOS Privacy / Screen Recording Active ===
    Row {
        id: recRow

        visible: root.isRecording
        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        Rectangle {
            width: 8
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: "#FF453A"

            SequentialAnimation on opacity {
                running: root.isRecording
                loops: Animation.Infinite
                NumberAnimation { to: 0.25; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
            }
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: `REC ${root.formatElapsed(Recorder.elapsed)}`
            color: "#ffffff"
            font: Tokens.font.mono.small
        }

        GlassRect {
            visible: root.expanded
            implicitWidth: 22
            implicitHeight: 22
            radius: 11
            glassLevel: 2
            color: Qt.alpha("#FF453A", 0.8)

            MaterialIcon {
                anchors.centerIn: parent
                text: "stop"
                color: "#ffffff"
                fontStyle: Tokens.font.icon.small
                fill: 1
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Recorder.stop()
            }
        }
    }

    // === STATE 1.25: Live Dynamic Island Notification Alert ===
    Row {
        id: notifRow

        visible: root.showNotif
        anchors.centerIn: parent
        spacing: 8

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "notifications_active"
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 150)
            text: root.notifTitle
            color: Colours.palette.m3onSurface
            font: Tokens.font.label.medium
            elide: Text.ElideRight
        }

        StyledText {
            visible: root.notifBody.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 120)
            text: root.notifBody
            color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
            font: Tokens.font.label.small
            elide: Text.ElideRight
        }

        TransportBtn {
            visible: root.expanded
            icon: "close"
            onClicked: root.notifVisible = false
        }
    }

    // === STATE 1.5: Inline Live Volume / Brightness HUD ===
    RowLayout {
        visible: root.showHud
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        MaterialIcon {
            text: root.hudIcon
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 5
            radius: 2.5
            color: Qt.alpha("#ffffff", Colours.light ? 0.20 : 0.14)
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * root.hudValue
                radius: 2.5
                color: Colours.palette.m3primary

                Behavior on width {
                    Anim {
                        type: Anim.FastSpatial
                    }
                }
            }
        }

        StyledText {
            text: root.hudLabel
            color: Colours.palette.m3onSurface
            font: Tokens.font.mono.small
        }
    }

    // === STATE 1.75: Built-in Pomodoro Focus Timer Live Activity ===
    Row {
        id: focusRow

        visible: root.showFocus
        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: LucidiaState.stopwatchMode ? "pace" : "timer"
            color: LucidiaState.stopwatchMode ? "#30D158" : "#FEBC2E"
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: LucidiaState.formatTimer(LucidiaState.focusRemainingSeconds)
            color: Colours.palette.m3onSurface
            font: Tokens.font.mono.small
        }

        Row {
            visible: root.expanded
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            TransportBtn {
                icon: LucidiaState.focusRunning ? "pause" : "play_arrow"
                accent: true
                onClicked: LucidiaState.toggleFocusPause()
            }

            TransportBtn {
                icon: LucidiaState.stopwatchMode ? "refresh" : "add"
                onClicked: LucidiaState.addFocusMinutes(5)
            }

            TransportBtn {
                icon: "close"
                onClicked: LucidiaState.stopFocus()
            }
        }
    }

    // === STATE 2: Polished Liquid Glass Live Media Dynamic Island ===
    Row {
        id: mediaRow

        visible: !root.isRecording && root.showMedia
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 6
        spacing: Tokens.spacing.small

        // Mini Rounded Album Art Thumbnail with glass ring
        Rectangle {
            width: 22
            height: 22
            radius: 11
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.alpha(Colours.palette.m3primary, 0.25)
            border.width: 1
            border.color: Colours.glass.borderStrong
            clip: true

            Image {
                anchors.fill: parent
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: root.artUrl.length === 0
                text: "music_note"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.small
            }
        }

        // Animated 3-bar Lunaris Pulse Equalizer
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: [0.55, 1.0, 0.7]

                Rectangle {
                    id: pulseBar

                    required property int index
                    required property real modelData

                    width: 2.5
                    height: root.isPlaying ? (5 + 9 * modelData) : 3.5
                    radius: 1.25
                    anchors.verticalCenter: parent.verticalCenter
                    color: Colours.palette.m3primary

                    SequentialAnimation on height {
                        running: root.isPlaying
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: 3.5 + (pulseBar.index === 1 ? 3 : 9)
                            duration: 300 + pulseBar.index * 90
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 13 - (pulseBar.index === 1 ? 0 : 4)
                            duration: 340 + pulseBar.index * 75
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        // Track Title
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.expanded ? 145 : 120)
            text: Players.active?.trackTitle ?? ""
            color: Colours.palette.m3onSurface
            font: Tokens.font.label.medium
            elide: Text.ElideRight
        }

        // Compact Clock Divider (when not hovered)
        StyledText {
            visible: !root.expanded
            anchors.verticalCenter: parent.verticalCenter
            text: Time.format(Units.twelveHourClock ? "hh:mm" : "HH:mm")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
            font: Tokens.font.label.small
        }

        // Hover-Expanded Transport Controls (Prev / Play-Pause / Next)
        Row {
            visible: root.expanded
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            TransportBtn {
                icon: "skip_previous"
                onClicked: Players.active?.previous()
            }

            TransportBtn {
                icon: root.isPlaying ? "pause" : "play_arrow"
                accent: true
                onClicked: Players.active?.togglePlaying()
            }

            TransportBtn {
                icon: "skip_next"
                onClicked: Players.active?.next()
            }

            // Shrink / collapse Dynamic Island back to compact clock pill
            TransportBtn {
                icon: "unfold_less"
                onClicked: root.collapsed = true
            }
        }
    }

    // === STATE 3: Sleek Idle / Shrunk Clock + Date + LineageOS Indicators ===
    Row {
        id: clockRow

        visible: !root.isRecording && !root.showNotif && !root.showHud && !root.showFocus && !root.showMedia
        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        // Mini expand music dot when media is playing while shrunk (click to re-expand!)
        Rectangle {
            visible: root.hasMedia && root.collapsed
            width: 8
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: Colours.palette.m3primary

            SequentialAnimation on opacity {
                running: root.hasMedia && root.collapsed && root.isPlaying
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                z: 10
                cursorShape: Qt.PointingHandCursor
                onClicked: root.collapsed = false
            }
        }

        // LineageOS Caffeine active dot
        MaterialIcon {
            visible: RuntimeState.inhibitIdle
            anchors.verticalCenter: parent.verticalCenter
            text: "local_cafe"
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Time.format("ddd d MMM")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.72)
            font: Tokens.font.label.medium
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3
            radius: 2
            color: Qt.alpha(Colours.palette.m3onSurface, 0.38)
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Time.format(Units.twelveHourClock ? "hh:mm AP" : "HH:mm")
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.small
        }
    }

    MouseArea {
        id: hoverArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        propagateComposedEvents: true
        cursorShape: Qt.PointingHandCursor
        onClicked: e => {
            if (e.button === Qt.RightButton && root.hasMedia) {
                root.collapsed = !root.collapsed;
                return;
            }
            if (root.showMedia && !root.isRecording) {
                root.screenState.dashboardTab = 1;
                root.screenState.dashboard = true;
            } else {
                root.screenState.dashboard = !root.screenState.dashboard;
            }
        }
    }

    component TransportBtn: GlassRect {
        id: tbtn

        required property string icon
        property bool accent: false
        signal clicked

        implicitWidth: 24
        implicitHeight: 24
        radius: 12
        glassLevel: accent ? 2 : 1
        color: accent ? Qt.alpha(Colours.palette.m3primary, 0.75) : Qt.alpha("#ffffff", Colours.light ? 0.25 : 0.10)

        MaterialIcon {
            anchors.centerIn: parent
            text: tbtn.icon
            color: tbtn.accent ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        MouseArea {
            anchors.fill: parent
            z: 10
            cursorShape: Qt.PointingHandCursor
            onClicked: tbtn.clicked()
        }
    }
}
