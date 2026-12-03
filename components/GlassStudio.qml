pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    implicitWidth: 370
    implicitHeight: col.implicitHeight + Tokens.padding.large * 2

    function applyPreset(tint: real, spec: real, bev: real, chrom: real, border: real): void {
        GlobalConfig.appearance.glass.enabled = true;
        GlobalConfig.appearance.glass.tintOpacity = tint;
        GlobalConfig.appearance.glass.specular = spec;
        GlobalConfig.appearance.glass.bevel = bev;
        GlobalConfig.appearance.glass.chromatic = chrom;
        GlobalConfig.appearance.glass.borderOpacity = border;
    }

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        // Header with macOS close dot
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.glassStudioOpen = false
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Glass Studio")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            Item {
                implicitWidth: 13
                implicitHeight: 1
            }
        }

        // 5 One-Click Liquid Glass Presets
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            PresetPill {
                label: "Crystal"
                onClicked: root.applyPreset(0.10, 1.05, 28, 0.65, 0.58)
            }
            PresetPill {
                label: "Tahoe"
                onClicked: root.applyPreset(0.16, 0.95, 26, 0.55, 0.52)
            }
            PresetPill {
                label: "Frosted"
                onClicked: root.applyPreset(0.28, 0.72, 20, 0.30, 0.42)
            }
            PresetPill {
                label: "Obsidian"
                onClicked: root.applyPreset(0.42, 0.85, 22, 0.40, 0.46)
            }
            PresetPill {
                label: "Prism"
                onClicked: root.applyPreset(0.14, 1.25, 34, 0.95, 0.70)
            }
        }

        // Live Shader Sliders
        StudioSlider {
            label: "Tint Opacity"
            value: GlobalConfig.appearance.glass.tintOpacity
            minVal: 0.06
            maxVal: 0.55
            displayText: `${Math.round(value * 100)}%`
            onEdited: v => GlobalConfig.appearance.glass.tintOpacity = v
        }

        StudioSlider {
            label: "Specular Rim"
            value: GlobalConfig.appearance.glass.specular
            minVal: 0.0
            maxVal: 1.4
            displayText: `${Math.round(value * 100)}%`
            onEdited: v => GlobalConfig.appearance.glass.specular = v
        }

        StudioSlider {
            label: "Lens Bevel"
            value: GlobalConfig.appearance.glass.bevel
            minVal: 8.0
            maxVal: 42.0
            displayText: `${Math.round(value)}px`
            onEdited: v => GlobalConfig.appearance.glass.bevel = v
        }

        StudioSlider {
            label: "Chromatic Prism"
            value: GlobalConfig.appearance.glass.chromatic
            minVal: 0.0
            maxVal: 1.0
            displayText: `${Math.round(value * 100)}%`
            onEdited: v => GlobalConfig.appearance.glass.chromatic = v
        }

        StudioSlider {
            label: "Rim Clarity"
            value: GlobalConfig.appearance.glass.borderOpacity
            minVal: 0.1
            maxVal: 0.9
            displayText: `${Math.round(value * 100)}%`
            onEdited: v => GlobalConfig.appearance.glass.borderOpacity = v
        }

        // Audio-Reactive Rim Toggle
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 21
            glassLevel: LucidiaState.audioReactiveRim ? 2 : 1
            color: LucidiaState.audioReactiveRim ? Qt.alpha(Colours.palette.m3primary, 0.28) : Colours.glass.cardSurface

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Tokens.padding.medium
                anchors.rightMargin: Tokens.padding.medium

                MaterialIcon {
                    text: "graphic_eq"
                    color: LucidiaState.audioReactiveRim ? Colours.palette.m3primary : Colours.palette.m3onSurface
                    fontStyle: Tokens.font.icon.medium
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Audio-Reactive Glass Rim")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.label.large
                }

                StyledText {
                    text: LucidiaState.audioReactiveRim ? Tr.tr("On") : Tr.tr("Off")
                    color: LucidiaState.audioReactiveRim ? Colours.palette.m3primary : Qt.alpha(Colours.palette.m3onSurface, 0.55)
                    font: Tokens.font.label.medium
                }
            }

            StateLayer {
                radius: parent.radius
                onClicked: LucidiaState.audioReactiveRim = !LucidiaState.audioReactiveRim
            }
        }

        // LineageOS LiveDisplay / Native Night Shift Warmth Toggle + Slider
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: nightCol.implicitHeight + Tokens.padding.medium * 1.5
            radius: Tokens.rounding.extraLarge
            glassLevel: LucidiaState.nightShiftEnabled ? 2 : 1
            color: LucidiaState.nightShiftEnabled ? Qt.alpha("#FF9F0A", 0.22) : Colours.glass.cardSurface

            ColumnLayout {
                id: nightCol

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true

                    MaterialIcon {
                        text: "nightlight"
                        color: LucidiaState.nightShiftEnabled ? "#FF9F0A" : Colours.palette.m3onSurface
                        fontStyle: Tokens.font.icon.medium
                        fill: LucidiaState.nightShiftEnabled ? 1 : 0
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Night Shift (Warm Filter)")
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.label.large
                    }

                    StyledText {
                        text: LucidiaState.nightShiftEnabled ? `${Math.round(LucidiaState.nightShiftStrength * 100)}%` : Tr.tr("Off")
                        color: LucidiaState.nightShiftEnabled ? "#FF9F0A" : Qt.alpha(Colours.palette.m3onSurface, 0.55)
                        font: Tokens.font.mono.small
                    }
                }

                StudioSlider {
                    visible: LucidiaState.nightShiftEnabled
                    label: "Warmth"
                    value: LucidiaState.nightShiftStrength
                    minVal: 0.10
                    maxVal: 0.85
                    displayText: `${Math.round(value * 100)}%`
                    onEdited: v => LucidiaState.nightShiftStrength = v
                }
            }

            StateLayer {
                z: -1
                radius: parent.radius
                onClicked: LucidiaState.nightShiftEnabled = !LucidiaState.nightShiftEnabled
            }
        }

        // Noctalia / macOS Layout & UX Toggles (Bar Position, Desktop Widgets, Hot Corners)
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            PresetPill {
                label: LucidiaState.barAtBottom ? "Bar: Bottom" : "Bar: Top"
                onClicked: LucidiaState.barAtBottom = !LucidiaState.barAtBottom
            }

            PresetPill {
                label: LucidiaState.desktopWidgetsEnabled ? "Widgets: On" : "Widgets: Off"
                onClicked: LucidiaState.desktopWidgetsEnabled = !LucidiaState.desktopWidgetsEnabled
            }

            PresetPill {
                label: LucidiaState.hotCornersEnabled ? "Corners: On" : "Corners: Off"
                onClicked: LucidiaState.hotCornersEnabled = !LucidiaState.hotCornersEnabled
            }
        }

        // macOS "About This Mac" style Lucidia System Identity Badge
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: aboutRow.implicitHeight + 16
            radius: Tokens.rounding.large
            glassLevel: 0
            glassHighlight: false

            RowLayout {
                id: aboutRow

                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                MaterialIcon {
                    text: "auto_awesome"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: `Lucidia · ${SysInfo.wm} · ${SysInfo.kernel}`
                    color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                    font: Tokens.font.mono.small
                    elide: Text.ElideRight
                }
            }
        }
    }

    component PresetPill: GlassRect {
        id: ppill

        required property string label
        signal clicked

        Layout.fillWidth: true
        implicitHeight: 28
        radius: 14
        glassLevel: 1

        StyledText {
            anchors.centerIn: parent
            text: ppill.label
            color: Colours.palette.m3onSurface
            font: Tokens.font.label.small
        }

        StateLayer {
            radius: parent.radius
            onClicked: ppill.clicked()
        }
    }

    component StudioSlider: ColumnLayout {
        id: ssl

        required property string label
        required property real value
        required property real minVal
        required property real maxVal
        required property string displayText

        signal edited(v: real)

        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: ssl.label
                color: Qt.alpha(Colours.palette.m3onSurface, 0.78)
                font: Tokens.font.label.medium
            }

            StyledText {
                text: ssl.displayText
                color: Colours.palette.m3primary
                font: Tokens.font.mono.small
            }
        }

        GlassRect {
            Layout.fillWidth: true
            implicitHeight: 20
            radius: 10
            glassLevel: 0
            glassHighlight: false
            clip: true

            readonly property real norm: Math.max(0, Math.min(1, (ssl.value - ssl.minVal) / Math.max(0.001, ssl.maxVal - ssl.minVal)))

            GlassRect {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(height, parent.width * parent.norm)
                radius: 10
                glassLevel: 2
                color: Qt.alpha(Colours.palette.m3primary, 0.58)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                preventStealing: true

                function updateAt(mx: real): void {
                    const n = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    ssl.edited(ssl.minVal + n * (ssl.maxVal - ssl.minVal));
                }

                onPressed: e => updateAt(e.x)
                onPositionChanged: e => {
                    if (pressed)
                        updateAt(e.x);
                }
            }
        }
    }
}
