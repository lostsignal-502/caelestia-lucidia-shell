pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Services
import qs.services

Singleton {
    id: root

    // Floating Lucidia overlay popovers (mutually exclusive)
    property bool glassStudioOpen: false
    property bool workspaceExposeOpen: false
    property bool clipboardOpen: false
    property bool scratchpadOpen: false
    property bool emojiPickerOpen: false
    property bool audioMixerOpen: false
    property bool bluetoothSheetOpen: false

    // Shell layout & UX toggles (Noctalia / COSMIC / macOS)
    property bool barAtBottom: false
    property bool desktopWidgetsEnabled: false
    property bool hotCornersEnabled: true

    // COSMIC / Hyprland live layout & gap controls
    property string hyprLayout: "dwindle"
    property int hyprGapPreset: 1 // 0 = Compact, 1 = Normal, 2 = Airy

    // Audio-reactive Liquid Glass specular rim toggle
    property bool audioReactiveRim: true
    property real audioBeatLevel: 0

    // Native Zero-Dependency Night Shift / LiveDisplay warm color filter
    property bool nightShiftEnabled: false
    property real nightShiftStrength: 0.45

    // Hyprland Translucent Glass Windows toggle
    property bool glassWindowsEnabled: false

    // Built-in Pomodoro Focus Timer & Stopwatch (rendered live inside Dynamic Island!)
    property bool focusVisible: false
    property bool focusRunning: false
    property bool focusSilencesNotifications: false
    property bool stopwatchMode: false
    property int focusTotalSeconds: 1500
    property int focusRemainingSeconds: 1500

    // Noctalia Daily Screen-Time Tracker (session app usage in seconds)
    property var appUsageMap: ({})
    property var topApps: []

    function closeAllPopovers(): void {
        glassStudioOpen = false;
        workspaceExposeOpen = false;
        clipboardOpen = false;
        scratchpadOpen = false;
        emojiPickerOpen = false;
        audioMixerOpen = false;
        bluetoothSheetOpen = false;
    }

    function toggleGlassStudio(): void {
        const next = !glassStudioOpen;
        closeAllPopovers();
        glassStudioOpen = next;
    }

    function toggleWorkspaceExpose(): void {
        const next = !workspaceExposeOpen;
        closeAllPopovers();
        workspaceExposeOpen = next;
    }

    function toggleClipboard(): void {
        const next = !clipboardOpen;
        closeAllPopovers();
        clipboardOpen = next;
    }

    function toggleScratchpad(): void {
        const next = !scratchpadOpen;
        closeAllPopovers();
        scratchpadOpen = next;
    }

    function toggleEmojiPicker(): void {
        const next = !emojiPickerOpen;
        closeAllPopovers();
        emojiPickerOpen = next;
    }

    function toggleAudioMixer(): void {
        const next = !audioMixerOpen;
        closeAllPopovers();
        audioMixerOpen = next;
    }

    function toggleBluetooth(): void {
        const next = !bluetoothSheetOpen;
        closeAllPopovers();
        bluetoothSheetOpen = next;
    }

    function toggleGlassWindows(): void {
        glassWindowsEnabled = !glassWindowsEnabled;
        const activeOp = glassWindowsEnabled ? "0.88" : "1.0";
        const inactiveOp = glassWindowsEnabled ? "0.78" : "1.0";
        Quickshell.execDetached(["hyprctl", "--batch", `keyword decoration:active_opacity ${activeOp} ; keyword decoration:inactive_opacity ${inactiveOp}`]);
    }

    function toggleHyprLayout(): void {
        hyprLayout = hyprLayout === "dwindle" ? "master" : "dwindle";
        Quickshell.execDetached(["hyprctl", "keyword", "general:layout", hyprLayout]);
    }

    function cycleHyprGaps(): void {
        hyprGapPreset = (hyprGapPreset + 1) % 3;
        const gapsIn = hyprGapPreset === 0 ? "3" : hyprGapPreset === 1 ? "7" : "13";
        const gapsOut = hyprGapPreset === 0 ? "6" : hyprGapPreset === 1 ? "14" : "24";
        Quickshell.execDetached(["hyprctl", "--batch", `keyword general:gaps_in ${gapsIn} ; keyword general:gaps_out ${gapsOut}`]);
    }

    function pinActiveWindow(): void {
        Quickshell.execDetached(["hyprctl", "--batch", "dispatch togglefloating ; dispatch pin"]);
    }

    function pickColor(): void {
        closeAllPopovers();
        Quickshell.execDetached(["sh", "-c", "HEX=$(hyprpicker -a); [ -n \"$HEX\" ] && notify-send -a Lucidia 'Color Picked' \"Copied $HEX to clipboard\""]);
    }

    function startQuietFocus(minutes: int): void {
        startFocus(minutes);
        focusSilencesNotifications = true;
    }

    function startFocus(minutes: int): void {
        focusSilencesNotifications = false;
        stopwatchMode = false;
        focusTotalSeconds = Math.max(60, minutes * 60);
        focusRemainingSeconds = focusTotalSeconds;
        focusVisible = true;
        focusRunning = true;
    }

    function startStopwatch(): void {
        focusSilencesNotifications = false;
        stopwatchMode = true;
        focusRemainingSeconds = 0;
        focusTotalSeconds = 0;
        focusVisible = true;
        focusRunning = true;
    }

    function toggleFocusPause(): void {
        if (!focusVisible) {
            startFocus(25);
            return;
        }
        focusRunning = !focusRunning;
    }

    function addFocusMinutes(mins: int): void {
        if (stopwatchMode) {
            focusRemainingSeconds = 0;
            return;
        }
        focusRemainingSeconds = Math.max(60, focusRemainingSeconds + mins * 60);
        focusTotalSeconds = Math.max(focusTotalSeconds, focusRemainingSeconds);
    }

    function stopFocus(): void {
        focusSilencesNotifications = false;
        focusRunning = false;
        focusVisible = false;
        stopwatchMode = false;
        focusRemainingSeconds = 1500;
        focusTotalSeconds = 1500;
    }

    function formatTimer(sec: int): string {
        const s = Math.max(0, sec);
        const m = Math.floor(s / 60);
        const r = s % 60;
        return `${m < 10 ? "0" : ""}${m}:${r < 10 ? "0" : ""}${r}`;
    }

    function formatDuration(sec: int): string {
        if (sec >= 3600) {
            const h = Math.floor(sec / 3600);
            const m = Math.floor((sec % 3600) / 60);
            return `${h}h ${m}m`;
        }
        if (sec >= 60)
            return `${Math.floor(sec / 60)}m`;
        return `${sec}s`;
    }

    // Ultra-lightweight 5-second Screen-Time tracker (0.2 Hz = ~0% CPU)
    Timer {
        running: true
        interval: 5000
        repeat: true
        onTriggered: {
            const cls = Hypr.activeToplevel?.lastIpcObject?.class;
            if (!cls || cls.length === 0)
                return;
            const map = Object.assign({}, root.appUsageMap);
            map[cls] = (map[cls] ?? 0) + 5;
            root.appUsageMap = map;

            const entries = Object.entries(map).map(([name, seconds]) => ({ name: name, seconds: seconds }));
            entries.sort((a, b) => b.seconds - a.seconds);
            const maxSec = entries.length > 0 ? Math.max(1, entries[0].seconds) : 1;
            root.topApps = entries.slice(0, 4).map(e => ({
                name: e.name,
                seconds: e.seconds,
                fraction: e.seconds / maxSec
            }));
        }
    }

    Timer {
        running: root.focusRunning
        interval: 1000
        repeat: true
        onTriggered: {
            if (root.stopwatchMode) {
                root.focusRemainingSeconds += 1;
            } else if (root.focusRemainingSeconds > 1) {
                root.focusRemainingSeconds -= 1;
            } else {
                root.focusRemainingSeconds = 0;
                root.focusRunning = false;
                Quickshell.execDetached(["notify-send", "-a", "Lucidia", "Focus Session Complete", "Take a short break!"]);
            }
        }
    }

    // Lazy CAVA binding: literal 0% CPU when music is not playing or audio-reactive rim is off!
    Loader {
        active: root.audioReactiveRim && (Players.active?.isPlaying ?? false)
        sourceComponent: Item {
            ServiceRef {
                service: Audio.cava
            }
        }
    }

    Timer {
        running: root.audioReactiveRim && (Players.active?.isPlaying ?? false)
        interval: 60
        repeat: true
        onTriggered: {
            const vals = Audio.cava.values;
            if (!vals || vals.length === 0) {
                root.audioBeatLevel = 0;
                return;
            }
            const bass = ((vals[0] ?? 0) + (vals[1] ?? 0) + (vals[2] ?? 0)) / 3.0;
            root.audioBeatLevel = Math.max(0, Math.min(1, bass * 1.15));
        }
        onRunningChanged: {
            if (!running)
                root.audioBeatLevel = 0;
        }
    }

    Behavior on audioBeatLevel {
        NumberAnimation {
            duration: 90
            easing.type: Easing.OutQuad
        }
    }
}
