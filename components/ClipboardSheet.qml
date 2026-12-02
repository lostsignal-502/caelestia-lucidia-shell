pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    property var entries: []
    property string filterText: ""

    readonly property var filteredEntries: {
        const q = filterText.trim().toLowerCase();
        if (!q)
            return entries.slice(0, 25);
        return entries.filter(e => e.preview.toLowerCase().includes(q)).slice(0, 25);
    }

    function reload(): void {
        entries = [];
        listProc.running = false;
        listProc.running = true;
    }

    function copyEntry(rawLine: string): void {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "_", rawLine]);
        LucidiaState.clipboardOpen = false;
    }

    function clearHistory(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
    }

    implicitWidth: 400
    implicitHeight: Math.min(480, col.implicitHeight + Tokens.padding.large * 2)

    Component.onCompleted: reload()
    onVisibleChanged: {
        if (visible)
            reload();
    }

    Process {
        id: listProc

        command: ["cliphist", "list"]
        stdout: SplitParser {
            onRead: line => {
                const tabIdx = line.indexOf("\t");
                const preview = tabIdx >= 0 ? line.slice(tabIdx + 1).trim() : line.trim();
                if (preview.length > 0 && root.entries.length < 60) {
                    const next = root.entries.slice();
                    next.push({ raw: line, preview: preview });
                    root.entries = next;
                }
            }
        }
    }

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        // Header with macOS close + clear
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.clipboardOpen = false
            }

            MacCloseButton {
                buttonSize: 13
                baseColor: "#FEBC2E"
                pressedColor: "#D89E24"
                glyphColor: "#5C3D00"
                onClicked: root.clearHistory()
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Clipboard")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            Item {
                implicitWidth: 32
                implicitHeight: 1
            }
        }

        // Compact Search Filter
        SearchBar {
            Layout.fillWidth: true
            topPadding: 8
            bottomPadding: 8
            placeholderText: Tr.tr("Filter clipboard history...")
            onTextChanged: root.filterText = text
        }

        // Empty state
        StyledText {
            visible: root.filteredEntries.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            text: Tr.tr("Clipboard is empty")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.55)
            font: Tokens.font.body.small
        }

        // Scrollable Liquid Glass History List
        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(320, contentHeight)
            clip: true
            spacing: 6
            model: root.filteredEntries

            delegate: GlassRect {
                id: clipItem

                required property var modelData

                width: ListView.view.width
                implicitHeight: 38
                radius: 19
                glassLevel: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8

                    MaterialIcon {
                        text: clipItem.modelData.preview.startsWith("[[ binary") ? "image" : "content_copy"
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: clipItem.modelData.preview
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: root.copyEntry(clipItem.modelData.raw)
                }
            }
        }
    }
}
