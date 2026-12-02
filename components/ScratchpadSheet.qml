pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    readonly property string notePath: `${Paths.state}/lucidia-notes.txt`
    readonly property int wordCount: {
        const t = editor.text.trim();
        return t.length === 0 ? 0 : t.split(/\s+/).length;
    }

    function saveNotes(): void {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "_", notePath, editor.text]);
    }

    implicitWidth: 380
    implicitHeight: 360

    FileView {
        id: noteFile

        path: root.notePath
        onLoaded: {
            if (editor.text.length === 0)
                editor.text = text();
        }
    }

    Timer {
        id: saveDebounce

        interval: 500
        onTriggered: root.saveNotes()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        // Header with macOS close + clear
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: {
                    root.saveNotes();
                    LucidiaState.scratchpadOpen = false;
                }
            }

            MacCloseButton {
                buttonSize: 13
                baseColor: "#FEBC2E"
                pressedColor: "#D89E24"
                glyphColor: "#5C3D00"
                onClicked: {
                    editor.text = "";
                    root.saveNotes();
                }
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Scratchpad")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            // 1-click Copy All pill
            GlassRect {
                implicitWidth: 56
                implicitHeight: 24
                radius: 12
                glassLevel: 1

                StyledText {
                    anchors.centerIn: parent
                    text: Tr.tr("Copy")
                    color: Colours.palette.m3primary
                    font: Tokens.font.label.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: Quickshell.execDetached(["wl-copy", editor.text])
                }
            }
        }

        // Frosted Liquid Glass Text Editor Well
        GlassRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.rounding.large
            glassLevel: 0
            glassHighlight: false
            clip: true

            Flickable {
                id: flick

                anchors.fill: parent
                anchors.margins: 12
                contentWidth: width
                contentHeight: Math.max(height, editor.implicitHeight)
                clip: true

                TextEdit {
                    id: editor

                    width: flick.width
                    wrapMode: TextEdit.Wrap
                    color: Colours.palette.m3onSurface
                    selectionColor: Qt.alpha(Colours.palette.m3primary, 0.35)
                    selectedTextColor: Colours.palette.m3onSurface
                    font: Tokens.font.body.small
                    selectByMouse: true
                    onTextChanged: saveDebounce.restart()

                    StyledText {
                        visible: editor.text.length === 0
                        text: Tr.tr("Jot down quick notes, commands, or links...")
                        color: Qt.alpha(Colours.palette.m3onSurface, 0.42)
                        font: editor.font
                    }
                }
            }
        }

        // Subtle Footer Stats
        RowLayout {
            Layout.fillWidth: true

            StyledText {
                text: `${root.wordCount} words · ${editor.text.length} chars`
                color: Qt.alpha(Colours.palette.m3onSurface, 0.52)
                font: Tokens.font.mono.small
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: Tr.tr("Auto-saved")
                color: Qt.alpha(Colours.palette.m3primary, 0.78)
                font: Tokens.font.label.small
            }
        }
    }
}
