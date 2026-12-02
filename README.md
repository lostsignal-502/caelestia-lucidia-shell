# Lucidia Shell

**A true optical-refraction Liquid Glass desktop shell for Hyprland & Quickshell**, forked from [caelestia-dots/shell](https://github.com/caelestia-dots/shell).

Instead of flat Material 3 Expressive surfaces and a 4-sided screen border frame, **Lucidia** replaces the entire visual language with **real-time optical Liquid Glass**, a **floating top island bar**, a **multi-state Dynamic Island**, **iOS-inspired widgets**, and **AOSP custom-ROM power features** (inspired by Lunaris-AOSP, LineageOS, AxionAOSP, and DescartesOS).

---

## Highlights

### True Optical Refraction Liquid Glass Engine (`Caelestia.Blobs`)
* **Real Snell-inspired curved-lens refraction**: Uploads your live wallpaper as a mipmapped GPU texture (`sampler2D backdropTex`) and bends/magnifies pixels inward along every SDF rounded corner and metaball fillet.
* **RGB Chromatic Prism Dispersion**: Samples R/G/B at slightly offset refraction indices along curved edges for subtle glass prism fringes.
* **Cursor-Tracked Specular Rim**: Tracks your pointer in real time so a silky specular shimmer glides along the curved glass rim.
* **Audio-Reactive Glass Rim**: Optionally pulses the glass rim gently to the bass beat of playing music (lazy-loaded—0% CPU when idle).
* **Built for Integrated GPUs**: Interior shader fast-path (single `textureLod` mipmap fetch for ~90% of pixels), zero-cost SDF drop shadows (no full-screen blur FBO), 720p mipmapped backdrop, zero-polish `markVisualDirty()` uniform path, lock-free texture lookups, and hidden-panel culling.

### Floating Top Island Bar & Multi-State Dynamic Island
* **Edge-to-Edge Desktop**: Removed the 4-sided screen border frame in favor of a sleek `42px` floating top glass capsule with a single top exclusion zone.
* **macOS Traffic-Light Window Controls**: Red closes the active window, Amber minimizes to `special:minimized` (with an automatic **Minimized Restore Pill**), Green toggles fullscreen.
* **Multi-State Dynamic Island**:
  * **Screen Recording**: Pulsing crimson `REC MM:SS` pill with hover Stop button.
  * **Live Notification Alerts**: Incoming notifications morph directly into the Dynamic Island for 4s with quick dismiss.
  * **Inline Volume & Brightness HUD**: Auto-expands into a glowing glass progress bar whenever volume/mute or screen brightness changes.
  * **Built-in Pomodoro Focus Timer**: `25:00` countdown live activity with hover `play/pause`, `+5m`, and `stop` controls.
  * **Shrinkable Live Media Island**: Album art thumbnail, animated 3-bar Pulse equalizer, bottom progress hairline, hover `prev / play-pause / next`, plus a shrink button (or right-click) to collapse back to a pulsing dot + clock.
* **Live Network Speed Monitor**: Real-time `↓ / ↑` traffic readout when active.
* **Mission Control / Workspace Exposé (`grid_view`)**: Floating glass strip showing open apps per workspace with 1-click switch and macOS red-dot window close.
* **Liquid Glass Clipboard Manager (`content_paste`)**: Native `cliphist` + `wl-copy` history popover with search, 1-click copy, and wipe.

### Revamped Control Center, Quick Settings & Glass Studio
* **2-Column Bento Control Center**: Hero profile + digital clock + weather card, macOS Tahoe floating segmented tabs, horizontal Apple Music glass media card, 3-ring `CPU / RAM / DISK` telemetry, and glowing-orb calendar.
* **Modular Quick Settings**: Floating full-pill toggles for **Wi-Fi**, **Caffeine** (Wayland `IdleInhibitor`), **Power Profile** (`Power Saver` / `Balanced` / `Performance`), **Silent / DND**, **Game Mode**, and **Light/Dark Glass**, plus capsule **Volume & Brightness** sliders and **Screenshot / Record / Focus 25m / Glass Studio** pills.
* **Live Glass Studio (`✨`)**: Real-time shader tuner with **5 presets** (`Crystal`, `Tahoe`, `Frosted`, `Obsidian`, `Prism`), **5 live sliders** (`Tint Opacity`, `Specular Rim`, `Lens Bevel`, `Chromatic Prism`, `Rim Clarity`), **Audio-Reactive Rim**, and a zero-dependency **Night Shift** warm color-temperature filter.
* **iOS-Style Performance Widgets**: Circular Liquid Glass CPU/GPU usage rings, translucent emerald/amber/red rising-liquid Battery Tank with glowing meniscus, and unified `GlassRect` Storage, Memory, and Network cards.
* **Spotlight Command Palette Launcher**, **Floating macOS Notification Sidebar**, **Circular Glass Power Dock**, **Liquid Glass Lockscreen**, and **macOS Fluid Spring Animations**.

---

## Quick Start

### Dependencies
* `quickshell` (Qt 6), `hyprland`, `cmake`, `ninja`, `libqalculate`, `pipewire`, `aubio`
* Optional for Clipboard Manager: `cliphist`, `wl-clipboard`

### Build & Run (Without Touching System Caelestia)
```bash
git clone https://github.com/lostsignal-502/caelestia-lucidia-shell.git
cd caelestia-lucidia-shell

# Build plugins & install ~/.local/bin/lucidia launcher:
./scripts/install-lucidia.sh

# Replace any running Caelestia/Quickshell instance with Lucidia:
lucidia --replace
```

Or run directly from the repo:
```bash
./scripts/run-lucidia.sh --replace
```

---

## Credits
* Upstream foundation & C++ services by [caelestia-dots/shell](https://github.com/caelestia-dots/shell)
* Feature inspirations from [Lunaris-AOSP](https://github.com/Lunaris-AOSP), [LineageOS](https://github.com/LineageOS), [AxionAOSP](https://github.com/AxionAOSP), and [DescartesOS](https://github.com/DescartesOS)
