pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Multimedia
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.services
import qs.utils
import qs.modules.dashboard.dash

RowLayout {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    readonly property bool hasMedia: !!Players.active && (Players.active.trackTitle?.length ?? 0) > 0
    readonly property real mediaProgress: {
        const p = Players.active;
        return p?.length ? Math.max(0, Math.min(1, (p.position % p.length) / p.length)) : 0;
    }

    spacing: Tokens.spacing.medium

    ServiceRef {
        service: Cpu
    }
    ServiceRef {
        service: Memory
    }
    ServiceRef {
        service: Storage
    }

    Timer {
        running: Players.active?.isPlaying ?? false
        interval: 1000
        repeat: true
        onTriggered: Players.active?.positionChanged()
    }

    // =========================================================================
    // LEFT COLUMN (~565px): Hero Profile+Clock+Weather + Modular Quick Settings
    // =========================================================================
    ColumnLayout {
        Layout.preferredWidth: 565
        Layout.alignment: Qt.AlignTop
        spacing: Tokens.spacing.medium

        // --- HERO CARD: Avatar + Greeting + System Identity + Live Clock & Weather ---
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: heroRow.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            RowLayout {
                id: heroRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                // Perfect Circular Liquid Glass Avatar (ClipRect clips Visual cleanly!)
                Item {
                    implicitWidth: 58
                    implicitHeight: 58

                    ClipRect {
                        anchors.fill: parent
                        radius: 29
                        color: Qt.alpha(Colours.palette.m3primary, 0.20)

                        Visual {
                            id: pfp

                            anchors.fill: parent
                            source: `${Paths.home}/.face`
                        }

                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: !pfp.ready
                            text: "person"
                            color: Colours.palette.m3onSurface
                            fontStyle: Tokens.font.icon.large
                            fill: 1
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 29
                        color: "transparent"
                        border.width: 1.5
                        border.color: Colours.glass.borderStrong
                    }

                    StateLayer {
                        radius: 29
                        onClicked: {
                            root.screenState.dashboard = false;
                            root.facePicker.open();
                        }
                    }
                }

                // User Greeting + WM + Uptime
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: SysInfo.user || "Lucidia"
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.title.medium
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: `${SysInfo.wm} · up ${SysInfo.uptimeShort}`
                        color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }
                }

                // Vertical Hairline Divider
                Rectangle {
                    implicitWidth: 1
                    implicitHeight: 40
                    color: Colours.glass.borderSubtle
                }

                // Live Digital Clock + Weather Glance
                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.alignment: Qt.AlignRight
                        text: Time.format(Units.twelveHourClock ? "hh:mm AP" : "HH:mm")
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.headline.small
                    }

                    Row {
                        Layout.alignment: Qt.AlignRight
                        spacing: 5

                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Weather.icon || "partly_cloudy_day"
                            color: Colours.palette.m3primary
                            fontStyle: Tokens.font.icon.small
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Weather.temp ? `${Weather.temp} · ${Weather.description}` : Time.format("ddd, MMM d")
                            color: Qt.alpha(Colours.palette.m3onSurface, 0.72)
                            font: Tokens.font.label.small
                        }
                    }
                }
            }
        }

        // --- QUICK SETTINGS CONTROL DECK (Floating capsules directly on the Liquid Glass canvas — no squarey box!) ---
        QuickSettings {
            id: qsContent

            Layout.fillWidth: true
        }
    }

    // =========================================================================
    // RIGHT COLUMN (~330px): Apple Music Media + Live Telemetry + Calendar
    // =========================================================================
    ColumnLayout {
        Layout.preferredWidth: 330
        Layout.alignment: Qt.AlignTop
        spacing: Tokens.spacing.medium

        // --- HORIZONTAL LIQUID GLASS NOW PLAYING CARD ---
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: mediaCol.implicitHeight + Tokens.padding.large * 1.6
            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            ColumnLayout {
                id: mediaCol

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium * 1.2
                spacing: Tokens.spacing.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    // Rounded Squircle Cover Art
                    Rectangle {
                        implicitWidth: 56
                        implicitHeight: 56
                        radius: Tokens.rounding.large
                        color: Qt.alpha(Colours.palette.m3primary, 0.16)
                        border.width: 1
                        border.color: Colours.glass.border
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: root.hasMedia ? Players.getArtUrl(Players.active) : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                        }

                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: !root.hasMedia || Players.getArtUrl(Players.active).length === 0
                            text: "music_note"
                            color: Colours.palette.m3primary
                            fontStyle: Tokens.font.icon.large
                        }
                    }

                    // Track Info
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: root.hasMedia ? Players.active.trackTitle : Tr.tr("Nothing Playing")
                            color: Colours.palette.m3onSurface
                            font: Tokens.font.title.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.hasMedia ? (Players.active.trackArtist || Tr.tr("Unknown Artist")) : Tr.tr("Play media to control here")
                            color: Qt.alpha(Colours.palette.m3onSurface, 0.62)
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }
                    }

                    // Compact Glass Transport Controls
                    Row {
                        spacing: 4

                        MediaBtn {
                            icon: "skip_previous"
                            onClicked: Players.active?.previous()
                        }

                        MediaBtn {
                            icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                            accent: true
                            onClicked: Players.active?.togglePlaying()
                        }

                        MediaBtn {
                            icon: "skip_next"
                            onClicked: Players.active?.next()
                        }
                    }
                }

                // Sleek Glass Progress Bar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Qt.alpha("#ffffff", Colours.light ? 0.18 : 0.10)
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * root.mediaProgress
                        radius: 2
                        color: Colours.palette.m3primary

                        Behavior on width {
                            Anim {
                                type: Anim.StandardLarge
                            }
                        }
                    }
                }
            }
        }

        // --- HORIZONTAL LIVE TELEMETRY (CPU · RAM · DISK) ---
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: teleRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            RowLayout {
                id: teleRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.small

                TelemetryRing {
                    Layout.fillWidth: true
                    icon: "memory"
                    label: "CPU"
                    value: Cpu.percentage
                    accent: Colours.palette.m3primary
                }

                TelemetryRing {
                    Layout.fillWidth: true
                    icon: "memory_alt"
                    label: "RAM"
                    value: Memory.percentage
                    accent: Colours.palette.m3tertiary
                }

                TelemetryRing {
                    Layout.fillWidth: true
                    icon: "hard_disk"
                    label: "DISK"
                    value: Storage.percentage
                    accent: Colours.palette.m3secondary
                }
            }
        }

        // --- NOCTALIA DAILY SCREEN-TIME TOP APPS CARD ---
        GlassRect {
            visible: LucidiaState.topApps.length > 0
            Layout.fillWidth: true
            implicitHeight: stCol.implicitHeight + Tokens.padding.medium * 1.8
            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            ColumnLayout {
                id: stCol

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    MaterialIcon {
                        text: "hourglass_top"
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Screen Time Today")
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.label.large
                    }
                }

                Repeater {
                    model: LucidiaState.topApps.slice(0, 3)

                    ColumnLayout {
                        id: stRow

                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true

                            StyledText {
                                Layout.fillWidth: true
                                text: stRow.modelData.name
                                color: Colours.palette.m3onSurface
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }

                            StyledText {
                                text: LucidiaState.formatDuration(stRow.modelData.seconds)
                                color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                                font: Tokens.font.mono.small
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 4
                            radius: 2
                            color: Qt.alpha("#ffffff", Colours.light ? 0.16 : 0.08)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(8, parent.width * stRow.modelData.fraction)
                                radius: 2
                                color: Colours.palette.m3primary
                            }
                        }
                    }
                }
            }
        }

        // --- COMPACT CALENDAR CARD ---
        GlassRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: calendar.implicitHeight
            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            Calendar {
                id: calendar

                screenState: root.screenState
            }
        }
    }

    component MediaBtn: GlassRect {
        id: mbtn

        required property string icon
        property bool accent: false
        signal clicked

        implicitWidth: 30
        implicitHeight: 30
        radius: 15
        glassLevel: accent ? 2 : 0
        color: accent ? Qt.alpha(Colours.palette.m3primary, 0.72) : Qt.alpha("#ffffff", Colours.light ? 0.20 : 0.08)

        MaterialIcon {
            anchors.centerIn: parent
            text: mbtn.icon
            color: mbtn.accent ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
            fontStyle: Tokens.font.icon.small
            fill: 1
        }

        StateLayer {
            radius: parent.radius
            onClicked: mbtn.clicked()
        }
    }

    component TelemetryRing: ColumnLayout {
        id: tring

        required property string icon
        required property string label
        required property real value
        required property color accent

        spacing: 4

        CircularProgress {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 48
            strokeWidth: 5
            fgColour: tring.accent
            bgColour: Qt.alpha("#ffffff", Colours.light ? 0.18 : 0.09)
            value: tring.value

            StyledText {
                anchors.centerIn: parent
                text: `${Math.round(tring.value * 100)}%`
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.small
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: tring.label
            color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
            font: Tokens.font.label.small
        }
    }
}
