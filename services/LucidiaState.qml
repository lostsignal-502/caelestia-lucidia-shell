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

    // Audio-reactive Liquid Glass specular rim toggle
    property bool audioReactiveRim: true
    property real audioBeatLevel: 0

    // Native Zero-Dependency Night Shift / LiveDisplay warm color filter
    property bool nightShiftEnabled: false
    property real nightShiftStrength: 0.45

    // Hyprland Translucent Glass Windows toggle (applies live opacity to app windows!)
    property bool glassWindowsEnabled: false

    // Built-in Pomodoro Focus Timer & Stopwatch (rendered live inside Dynamic Island!)
    property bool focusVisible: false
    property bool focusRunning: false
    property bool stopwatchMode: false
    property int focusTotalSeconds: 1500
    property int focusRemainingSeconds: 1500

    function closeAllPopovers(): void {
        glassStudioOpen = false;
        workspaceExposeOpen = false;
        clipboardOpen = false;
        scratchpadOpen = false;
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

    function toggleGlassWindows(): void {
        glassWindowsEnabled = !glassWindowsEnabled;
        const activeOp = glassWindowsEnabled ? "0.88" : "1.0";
        const inactiveOp = glassWindowsEnabled ? "0.78" : "1.0";
        Quickshell.execDetached(["hyprctl", "--batch", `keyword decoration:active_opacity ${activeOp} ; keyword decoration:inactive_opacity ${inactiveOp}`]);
    }

    function pickColor(): void {
        closeAllPopovers();
        Quickshell.execDetached(["sh", "-c", "HEX=$(hyprpicker -a); [ -n \"$HEX\" ] && notify-send -a Lucidia 'Color Picked' \"Copied $HEX to clipboard\""]);
    }

    function startFocus(minutes: int): void {
        stopwatchMode = false;
        focusTotalSeconds = Math.max(60, minutes * 60);
        focusRemainingSeconds = focusTotalSeconds;
        focusVisible = true;
        focusRunning = true;
    }

    function startStopwatch(): void {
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
