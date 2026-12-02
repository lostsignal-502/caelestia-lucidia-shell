pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    readonly property var workspacesList: {
        const list = Hypr.workspaces.values.filter(w => w.id > 0 && w.toplevels.values.length > 0);
        list.sort((a, b) => a.id - b.id);
        return list;
    }

    implicitWidth: Math.min(880, Math.max(360, contentCol.implicitWidth + Tokens.padding.large * 2))
    implicitHeight: contentCol.implicitHeight + Tokens.padding.large * 2

    ColumnLayout {
        id: contentCol

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.workspaceExposeOpen = false
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Mission Control")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            Item {
                implicitWidth: 13
                implicitHeight: 1
            }
        }

        // Empty state
        StyledText {
            visible: root.workspacesList.length === 0
            Layout.alignment: Qt.AlignHCenter
            text: Tr.tr("No open windows across workspaces")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.6)
            font: Tokens.font.body.small
        }

        // Horizontal strip of Workspace Exposé Cards
        RowLayout {
            visible: root.workspacesList.length > 0
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            Repeater {
                model: root.workspacesList

                GlassRect {
                    id: wsCard

                    required property var modelData
                    readonly property bool isActive: Hypr.focusedWorkspace?.id === modelData.id

                    Layout.preferredWidth: 205
                    Layout.alignment: Qt.AlignTop
                    implicitHeight: wsInner.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.extraLarge
                    glassLevel: isActive ? 2 : 1
                    border.color: isActive ? Colours.glass.borderStrong : Colours.glass.borderSubtle

                    ColumnLayout {
                        id: wsInner

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        spacing: 6

                        // Workspace header pill (click to switch!)
                        RowLayout {
                            Layout.fillWidth: true

                            StyledText {
                                Layout.fillWidth: true
                                text: `Workspace ${wsCard.modelData.id}`
                                color: wsCard.isActive ? Colours.palette.m3primary : Colours.palette.m3onSurface
                                font: Tokens.font.label.large
                            }

                            StyledText {
                                text: `${wsCard.modelData.toplevels.values.length}`
                                color: Qt.alpha(Colours.palette.m3onSurface, 0.55)
                                font: Tokens.font.mono.small
                            }
                        }

                        // Open apps in this workspace
                        Repeater {
                            model: wsCard.modelData.toplevels.values

                            GlassRect {
                                id: appRow

                                required property var modelData

                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: 15
                                glassLevel: 0
                                glassHighlight: false

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 6

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: appRow.modelData?.title || appRow.modelData?.lastIpcObject?.class || "Window"
                                        color: Colours.palette.m3onSurface
                                        font: Tokens.font.label.small
                                        elide: Text.ElideRight
                                    }

                                    // macOS red dot closes that specific window!
                                    MacCloseButton {
                                        buttonSize: 11
                                        onClicked: {
                                            const addr = appRow.modelData?.address;
                                            if (addr)
                                                Hypr.dispatch(`closewindow address:0x${addr}`);
                                        }
                                    }
                                }

                                StateLayer {
                                    radius: parent.radius
                                    onClicked: {
                                        Hypr.dispatch(`workspace ${wsCard.modelData.id}`);
                                        LucidiaState.workspaceExposeOpen = false;
                                    }
                                }
                            }
                        }
                    }

                    StateLayer {
                        z: -1
                        radius: parent.radius
                        onClicked: {
                            Hypr.dispatch(`workspace ${wsCard.modelData.id}`);
                            LucidiaState.workspaceExposeOpen = false;
                        }
                    }
                }
            }
        }
    }
}
