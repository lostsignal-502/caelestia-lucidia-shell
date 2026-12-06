pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    property HyprlandToplevel movingWindow

    readonly property var numberedWorkspaces: Hypr.workspaces.values
        .filter(workspace => workspace.id > 0)
        .sort((a, b) => a.id - b.id)
    readonly property var moveOptions: numberedWorkspaces
        .filter(workspace => workspace.id !== movingWindow?.workspace?.id)
        .map(workspace => ({ label: Tr.tr("Workspace %1").arg(workspace.name), id: workspace.id }))
        .concat([{ label: Tr.tr("New desktop"), id: Hypr.nextFreeWorkspace() }])

    readonly property string query: search.text.trim().toLowerCase()
    readonly property var workspacesList: Hypr.workspaces.values
        .map(workspace => ({
            workspace,
            windows: workspace.toplevels.values.filter(window => !query
                || (window.title ?? "").toLowerCase().includes(query)
                || (window.lastIpcObject?.class ?? "").toLowerCase().includes(query)
                || (workspace.name ?? "").toLowerCase().includes(query))
        }))
        .filter(group => group.windows.length > 0)
        .sort((a, b) => a.workspace.id - b.workspace.id)

    implicitWidth: 560
    implicitHeight: contentCol.implicitHeight + Tokens.padding.large * 2

    function activateWindow(window: var): void {
        if (window) {
            Hypr.focusWindow(window);
            LucidiaState.workspaceExposeOpen = false;
        }
    }

    ColumnLayout {
        id: contentCol

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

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
                text: Tr.tr("Task view")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            IconTextButton {
                icon: "add"
                text: Tr.tr("New desktop")
                type: IconTextButton.Tonal
                onClicked: {
                    Hypr.focusDesktopWorkspace(String(Hypr.nextFreeWorkspace()));
                    LucidiaState.workspaceExposeOpen = false;
                }
            }
        }

        RowLayout {
            visible: root.numberedWorkspaces.length > 0
            Layout.fillWidth: true

            Flickable {
                Layout.fillWidth: true
                implicitHeight: desktopButtons.implicitHeight
                contentWidth: desktopButtons.implicitWidth
                flickableDirection: Flickable.HorizontalFlick
                clip: true

                Row {
                    id: desktopButtons

                    spacing: Tokens.spacing.small

                    Repeater {
                        model: root.numberedWorkspaces

                        TextButton {
                            required property HyprlandWorkspace modelData

                            text: modelData.name
                            type: modelData.id === Hypr.focusedWorkspace?.id ? TextButton.Tonal : TextButton.Text
                            Accessible.name: Tr.tr("Switch to workspace %1").arg(modelData.name)
                            onClicked: {
                                Hypr.focusWorkspace(modelData.id);
                                LucidiaState.workspaceExposeOpen = false;
                            }
                        }
                    }
                }
            }
        }

        SearchBar {
            id: search

            Layout.fillWidth: true
            placeholderText: Tr.tr("Find a window or workspace")
            onAccepted: root.activateWindow(root.workspacesList[0]?.windows[0])
            Keys.onEscapePressed: LucidiaState.workspaceExposeOpen = false
            Component.onCompleted: forceActiveFocus()
        }

        GlassRect {
            Layout.fillWidth: true
            visible: !!root.movingWindow
            implicitHeight: moveControls.implicitHeight + Tokens.padding.small * 2
            glassLevel: 2

            RowLayout {
                id: moveControls

                anchors.fill: parent
                anchors.margins: Tokens.padding.small

                Controls.ComboBox {
                    id: destination

                    Layout.fillWidth: true
                    Accessible.name: Tr.tr("Destination desktop")
                    model: root.moveOptions
                    textRole: "label"
                    valueRole: "id"
                }

                TextButton {
                    text: Tr.tr("Move window")
                    type: TextButton.Tonal
                    onClicked: {
                        Hypr.moveWindowToWorkspace(root.movingWindow, destination.currentValue);
                        root.movingWindow = null;
                        search.forceActiveFocus();
                    }
                }

                IconButton {
                    icon: "close"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Cancel moving window")
                    onClicked: root.movingWindow = null
                }
            }
        }

        StyledText {
            visible: root.workspacesList.length === 0
            Layout.alignment: Qt.AlignHCenter
            text: root.query ? Tr.tr("No matching windows") : Tr.tr("No open windows")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        Controls.ScrollView {
            id: scroll

            visible: root.workspacesList.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(410, cards.implicitHeight)
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                id: cards

                width: scroll.availableWidth
                spacing: Tokens.spacing.small

                Repeater {
                    model: root.workspacesList

                    GlassRect {
                        id: wsCard

                        required property var modelData
                        readonly property bool isActive: Hypr.focusedWorkspace?.id === modelData.workspace.id

                        Layout.fillWidth: true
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
                                    text: wsCard.modelData.workspace.id > 0 ? Tr.tr("Workspace %1").arg(wsCard.modelData.workspace.name) : Hypr.trimWsName(wsCard.modelData.workspace.name)
                                    color: wsCard.isActive ? Colours.palette.m3primary : Colours.palette.m3onSurface
                                    font: Tokens.font.label.large
                                }

                                StyledText {
                                    text: `${wsCard.modelData.windows.length}`
                                    color: Qt.alpha(Colours.palette.m3onSurface, 0.55)
                                    font: Tokens.font.mono.small
                                }
                            }

                            // Open apps in this workspace
                            Repeater {
                                model: wsCard.modelData.windows

                                GlassRect {
                                    id: appRow

                                    required property var modelData

                                    Layout.fillWidth: true
                                    implicitHeight: 30
                                    radius: 15
                                    glassLevel: 0
                                    glassHighlight: false

                                    StateLayer {
                                        radius: parent.radius
                                        onClicked: {
                                            root.activateWindow(appRow.modelData);
                                        }
                                    }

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

                                        IconButton {
                                            implicitWidth: 24
                                            implicitHeight: 24
                                            font: Tokens.font.icon.small
                                            icon: "drive_file_move"
                                            type: root.movingWindow === appRow.modelData ? IconButton.Tonal : IconButton.Text
                                            disabled: appRow.modelData.lastIpcObject?.pinned ?? false
                                            Accessible.name: Tr.tr("Choose another desktop for this window")
                                            onClicked: {
                                                root.movingWindow = appRow.modelData;
                                                destination.currentIndex = 0;
                                            }
                                        }

                                        // macOS red dot closes that specific window!
                                        MacCloseButton {
                                            buttonSize: 11
                                            onClicked: {
                                                Hypr.closeWindow(appRow.modelData);
                                            }
                                        }
                                    }

                                }
                            }
                        }

                        StateLayer {
                            z: -1
                            radius: parent.radius
                            onClicked: {
                                Hypr.focusWorkspace(wsCard.modelData.workspace.id);
                                LucidiaState.workspaceExposeOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
