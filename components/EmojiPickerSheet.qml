pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    property string query: ""

    readonly property var catalog: [
        { g: "😀", k: "smile happy grin" }, { g: "😂", k: "laugh lol joy" }, { g: "🥹", k: "tears touched cute" },
        { g: "😍", k: "love heart eyes" }, { g: "😎", k: "cool sunglasses" }, { g: "🤔", k: "think hmm" },
        { g: "😭", k: "cry sad sob" }, { g: "🤯", k: "mind blown explode" }, { g: "🥳", k: "party celebrate" },
        { g: "😴", k: "sleep tired" }, { g: "🤝", k: "handshake deal" }, { g: "👍", k: "thumbs up ok yes" },
        { g: "👎", k: "thumbs down no" }, { g: "👏", k: "clap bravo" }, { g: "🙏", k: "please thanks pray" },
        { g: "🔥", k: "fire lit hot" }, { g: "✨", k: "sparkles magic glass" }, { g: "⚡", k: "lightning bolt fast" },
        { g: "💎", k: "gem diamond crystal" }, { g: "🚀", k: "rocket launch ship" }, { g: "💯", k: "100 perfect" },
        { g: "❤️", k: "heart red love" }, { g: "💜", k: "purple heart" }, { g: "🩵", k: "blue cyan heart" },
        { g: "🎉", k: "confetti tada party" }, { g: "🎵", k: "music note song" }, { g: "🎧", k: "headphones audio" },
        { g: "💻", k: "laptop code dev" }, { g: "🐧", k: "linux penguin" }, { g: "🌙", k: "moon night" },
        { g: "☀️", k: "sun day bright" }, { g: "☕", k: "coffee caffeine" }, { g: "🎮", k: "game controller" },
        { g: "📸", k: "camera screenshot" }, { g: "📌", k: "pin tack" }, { g: "✅", k: "check done yes" },
        { g: "❌", k: "cross x no" }, { g: "⚠️", k: "warn alert" }, { g: "→", k: "arrow right" },
        { g: "←", k: "arrow left" }, { g: "↑", k: "arrow up" }, { g: "↓", k: "arrow down" },
        { g: "•", k: "bullet dot" }, { g: "·", k: "middle dot" }, { g: "—", k: "em dash" },
        { g: "⌘", k: "command mac key" }, { g: "⌥", k: "option alt mac" }, { g: "⇧", k: "shift key" }
    ]

    readonly property var filtered: {
        const q = query.trim().toLowerCase();
        if (!q)
            return catalog;
        return catalog.filter(item => item.k.includes(q) || item.g.includes(q));
    }

    implicitWidth: 360
    implicitHeight: Math.min(400, col.implicitHeight + Tokens.padding.large * 2)

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.emojiPickerOpen = false
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Emoji & Symbols")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            Item {
                implicitWidth: 13
                implicitHeight: 1
            }
        }

        SearchBar {
            Layout.fillWidth: true
            topPadding: 8
            bottomPadding: 8
            placeholderText: Tr.tr("Search emoji or symbol...")
            onTextChanged: root.query = text
        }

        GridView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(250, Math.max(46, Math.ceil(root.filtered.length / 8) * 42))
            cellWidth: Math.floor(width / 8)
            cellHeight: 42
            clip: true
            model: root.filtered

            delegate: GlassRect {
                id: cell

                required property var modelData

                width: GridView.view.cellWidth - 4
                height: 38
                radius: 12
                glassLevel: 0
                glassHighlight: false
                color: cellState.containsMouse ? Colours.glass.surfaceElevated : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: cell.modelData.g
                    font.pixelSize: 20
                }

                StateLayer {
                    id: cellState

                    radius: parent.radius
                    onClicked: {
                        Quickshell.execDetached(["wl-copy", cell.modelData.g]);
                        LucidiaState.emojiPickerOpen = false;
                    }
                }
            }
        }
    }
}
