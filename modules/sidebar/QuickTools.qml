pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.launcher.services
import qs.services
import qs.utils

Controls.ScrollView {
    id: root

    required property ScreenState screenState

    padding: Tokens.padding.medium
    contentWidth: availableWidth
    clip: true

    readonly property var apps: visible ? Apps.search("").sort((a, b) => a.name.localeCompare(b.name)) : []
    readonly property int page: screenState.quickToolsPage
    property int pairSlot
    readonly property int firstIndex: apps.findIndex(app => app.id === QuickToolsState.appId(pairSlot, 0))
    readonly property int secondIndex: apps.findIndex(app => app.id === QuickToolsState.appId(pairSlot, 1))

    function closeSidebar(): void {
        screenState.sidebar = false;
    }

    ColumnLayout {
        width: root.availableWidth
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            visible: root.page < 4

            Repeater {
                model: [Tr.tr("Tools"), Tr.tr("App pairs"), Tr.tr("Files"), Tr.tr("Snap")]

                TextButton {
                    required property int index
                    required property string modelData

                    Layout.fillWidth: true
                    horizontalPadding: Tokens.padding.small
                    text: modelData
                    type: root.page === index ? TextButton.Tonal : TextButton.Text
                    onClicked: root.screenState.openQuickTools(index)
                }
            }
        }

        Tool {
            visible: root.page === 0
            icon: "screenshot_region"
            text: Tr.tr("Copy a screen region")
            onClicked: {
                root.closeSidebar();
                ShellState.captureRegionRequested();
            }
        }

        Tool {
            visible: root.page === 0
            icon: "colorize"
            text: Tr.tr("Pick a screen color")
            onClicked: {
                root.closeSidebar();
                LucidiaState.pickColor();
            }
        }

        Tool {
            visible: root.page === 0
            icon: "edit_note"
            text: Tr.tr("Open scratchpad")
            onClicked: {
                root.closeSidebar();
                LucidiaState.toggleScratchpad();
            }
        }

        Tool {
            visible: root.page === 0
            icon: "content_paste"
            text: Tr.tr("Open clipboard history")
            onClicked: {
                root.closeSidebar();
                LucidiaState.toggleClipboard();
            }
        }

        Tool {
            visible: root.page === 0
            icon: "tune"
            text: Tr.tr("Open audio mixer")
            onClicked: {
                root.closeSidebar();
                LucidiaState.toggleAudioMixer();
            }
        }

        Tool {
            visible: root.page === 0
            icon: "grid_view"
            text: Tr.tr("Show workspaces")
            onClicked: {
                root.closeSidebar();
                LucidiaState.toggleWorkspaceExpose();
            }
        }

        Controls.ComboBox {
            visible: root.page === 1
            Layout.fillWidth: true
            model: [Tr.tr("Pair 1"), Tr.tr("Pair 2"), Tr.tr("Pair 3")]
            currentIndex: root.pairSlot
            Accessible.name: Tr.tr("Saved app pair")
            onActivated: index => root.pairSlot = index
        }

        AppPicker {
            visible: root.page === 1
            currentIndex: root.firstIndex
            Accessible.name: Tr.tr("First app")
            onActivated: index => QuickToolsState.setApp(root.pairSlot, 0, root.apps[index].id)
        }

        AppPicker {
            visible: root.page === 1
            currentIndex: root.secondIndex
            Accessible.name: Tr.tr("Second app")
            onActivated: index => QuickToolsState.setApp(root.pairSlot, 1, root.apps[index].id)
        }

        Tool {
            visible: root.page === 1
            icon: "splitscreen"
            text: Tr.tr("Launch both apps")
            type: IconTextButton.Tonal
            disabled: root.firstIndex < 0 || root.secondIndex < 0 || root.firstIndex === root.secondIndex
            onClicked: {
                const first = root.apps[root.firstIndex];
                const second = root.apps[root.secondIndex];
                root.closeSidebar();
                Apps.launch(first);
                Apps.launch(second);
            }
        }

        QuickLinks {
            visible: root.page === 4
            Layout.fillWidth: true
            screenState: root.screenState
        }

        SnapLayouts {
            visible: root.page === 3
            Layout.fillWidth: true
            screenState: root.screenState
        }

        GlassRect {
            Layout.fillWidth: true
            implicitHeight: addFile.implicitHeight + Tokens.padding.medium * 2
            visible: root.page === 2
            glassLevel: 0
            border.color: drop.containsDrag ? Colours.palette.m3primary : Colours.glass.borderSubtle

            IconTextButton {
                id: addFile

                anchors.centerIn: parent
                type: IconTextButton.Text
                icon: "note_add"
                text: Tr.tr("Add or drop files")
                onClicked: ShellState.fileShelfPickerRequested(root.screenState)
            }

            DropArea {
                id: drop

                anchors.fill: parent
                onEntered: drag => drag.accepted = drag.hasUrls && drag.urls.some(url => url.toString().startsWith("file:///"))
                onDropped: event => {
                    QuickToolsState.addFiles(event.urls);
                    event.acceptProposedAction();
                }
            }
        }

        Repeater {
            model: root.page === 2 ? QuickToolsState.files : []

            RowLayout {
                id: fileRow

                required property string modelData
                readonly property string path: Paths.toLocalFile(modelData)

                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: fileRow.path.slice(fileRow.path.lastIndexOf("/") + 1) || fileRow.path
                    elide: Text.ElideMiddle
                }

                IconButton {
                    icon: "open_in_new"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Open file")
                    onClicked: Qt.openUrlExternally(fileRow.modelData)
                }

                IconButton {
                    icon: "content_copy"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Copy file path")
                    onClicked: Quickshell.execDetached(["wl-copy", "--", fileRow.path])
                }

                IconButton {
                    icon: "remove_circle_outline"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Remove from shelf")
                    onClicked: QuickToolsState.removeFile(fileRow.modelData)
                }
            }
        }

    }

    component Tool: IconTextButton {
        Layout.fillWidth: true
        type: IconTextButton.Text
    }

    component AppPicker: Controls.ComboBox {
        Layout.fillWidth: true
        model: root.apps
        textRole: "name"
        displayText: currentIndex < 0 ? Tr.tr("Choose an app") : currentText
    }
}
