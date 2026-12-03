pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    implicitWidth: 360
    implicitHeight: Math.min(440, col.implicitHeight + Tokens.padding.large * 2)

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.audioMixerOpen = false
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Audio Mixer")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            // 1-click Cycle Output Device Pill
            GlassRect {
                implicitWidth: 64
                implicitHeight: 24
                radius: 12
                glassLevel: 1

                StyledText {
                    anchors.centerIn: parent
                    text: Tr.tr("Output")
                    color: Colours.palette.m3primary
                    font: Tokens.font.label.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: Audio.cycleNextAudioOutput()
                }
            }
        }

        // Master Volume Capsule
        MixerRow {
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            label: Audio.sink?.description || Audio.sink?.name || Tr.tr("Master Output")
            volume: Math.min(1, Audio.volume)
            muted: Audio.muted
            onVolumeEdited: v => Audio.setVolume(v)
            onMuteToggled: {
                if (Audio.sink?.audio)
                    Audio.sink.audio.muted = !Audio.sink.audio.muted;
            }
        }

        // Divider + Per-App Streams Section (KDE Plasma 6 style)
        StyledText {
            text: Tr.tr("Applications")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.58)
            font: Tokens.font.label.small
        }

        StyledText {
            visible: Audio.streams.length === 0
            Layout.alignment: Qt.AlignHCenter
            text: Tr.tr("No active app audio streams")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.45)
            font: Tokens.font.body.small
        }

        Repeater {
            model: Audio.streams

            MixerRow {
                id: appRow

                required property PwNode modelData

                icon: Icons.getVolumeIcon(Audio.getStreamVolume(modelData), Audio.getStreamMuted(modelData))
                label: Audio.getStreamName(modelData) || "App"
                volume: Math.min(1, Audio.getStreamVolume(modelData))
                muted: Audio.getStreamMuted(modelData)
                onVolumeEdited: v => Audio.setStreamVolume(appRow.modelData, v)
                onMuteToggled: Audio.setStreamMuted(appRow.modelData, !Audio.getStreamMuted(appRow.modelData))
            }
        }
    }

    component MixerRow: ColumnLayout {
        id: mrow

        required property string icon
        required property string label
        required property real volume
        required property bool muted

        signal volumeEdited(v: real)
        signal muteToggled

        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            StyledText {
                Layout.fillWidth: true
                text: mrow.label
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.medium
                elide: Text.ElideRight
            }

            StyledText {
                text: mrow.muted ? Tr.tr("Muted") : `${Math.round(mrow.volume * 100)}%`
                color: mrow.muted ? Qt.alpha(Colours.palette.m3onSurface, 0.45) : Colours.palette.m3primary
                font: Tokens.font.mono.small
            }
        }

        GlassRect {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 15
            glassLevel: 0
            glassHighlight: false
            clip: true

            GlassRect {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(height, parent.width * (mrow.muted ? 0 : mrow.volume))
                radius: 15
                glassLevel: 2
                color: mrow.muted ? Qt.alpha("#ffffff", 0.08) : Qt.alpha(Colours.palette.m3primary, 0.52)
            }

            MaterialIcon {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                z: 2
                text: mrow.icon
                color: Colours.palette.m3onSurface
                fontStyle: Tokens.font.icon.small
                fill: 1
            }

            MouseArea {
                anchors.fill: parent
                z: 3
                cursorShape: Qt.PointingHandCursor
                preventStealing: true

                function applyX(mx: real): void {
                    mrow.volumeEdited(Math.max(0, Math.min(1, mx / Math.max(1, width))));
                }

                onPressed: e => {
                    if (e.x < 30)
                        mrow.muteToggled();
                    else
                        applyX(e.x);
                }
                onPositionChanged: e => {
                    if (pressed)
                        applyX(e.x);
                }
            }
        }
    }
}
