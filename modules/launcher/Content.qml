pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge

    readonly property real modeStripHeight: modes.implicitHeight + Tokens.spacing.small
    readonly property real pinnedHeight: pins.visible ? pins.implicitHeight + Tokens.spacing.small : 0

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + modeStripHeight + pinnedHeight + listWrapper.height + padding * 2 + Tokens.spacing.large

    // Spotlight-style Search Bar at the TOP
    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: Tr.tr("Search apps or type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        onAccepted: {
            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: list.currentList?.decrementCurrentIndex()
        Keys.onDownPressed: list.currentList?.incrementCurrentIndex()

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher)
                    search.text = "";
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }

    RowLayout {
        id: modes

        anchors.top: search.bottom
        anchors.topMargin: Tokens.spacing.small
        anchors.left: search.left
        anchors.right: search.right
        spacing: Tokens.spacing.small

        IconTextButton {
            Layout.fillWidth: true
            text: Tr.tr("Apps")
            icon: "apps"
            type: (!search.text.startsWith(GlobalConfig.launcher.actionPrefix)) ? IconTextButton.Tonal : IconTextButton.Text
            onClicked: root.setSearchMode("")
        }

        IconTextButton {
            Layout.fillWidth: true
            text: Tr.tr("Commands")
            icon: "terminal"
            type: (search.text.startsWith(GlobalConfig.launcher.actionPrefix) && !search.text.startsWith(GlobalConfig.launcher.actionPrefix + "calc ") && !list.showWallpapers) ? IconTextButton.Tonal : IconTextButton.Text
            onClicked: root.setSearchMode(GlobalConfig.launcher.actionPrefix)
        }

        IconTextButton {
            Layout.fillWidth: true
            text: Tr.tr("Calculator")
            icon: "calculate"
            type: (search.text.startsWith(GlobalConfig.launcher.actionPrefix + "calc ")) ? IconTextButton.Tonal : IconTextButton.Text
            onClicked: root.setSearchMode(GlobalConfig.launcher.actionPrefix + "calc ")
        }

        IconTextButton {
            Layout.fillWidth: true
            text: Tr.tr("Wallpapers")
            icon: "wallpaper"
            type: (list.showWallpapers) ? IconTextButton.Tonal : IconTextButton.Text
            onClicked: root.setSearchMode(GlobalConfig.launcher.actionPrefix + "wallpaper ")
        }
    }

    ColumnLayout {
        id: pins

        anchors.top: modes.bottom
        anchors.topMargin: Tokens.spacing.small
        anchors.left: modes.left
        anchors.right: modes.right
        visible: search.text.length === 0 && Apps.pinnedApps.length > 0

        StyledText {
            text: Tr.tr("Pinned apps")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.large
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            uniformCellWidths: true

            Repeater {
                model: pins.visible ? Apps.pinnedApps : []

                GlassRect {
                    id: pin

                    required property DesktopEntry modelData

                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    implicitHeight: 56
                    glassLevel: 0

                    Column {
                        anchors.centerIn: parent
                        width: Math.max(0, pin.width - Tokens.padding.small * 2)
                        spacing: Tokens.spacing.extraSmall

                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitSize: 24
                            source: Quickshell.iconPath(pin.modelData.icon, "image-missing")
                        }

                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: pin.modelData.name
                            elide: Text.ElideRight
                            font: Tokens.font.label.small
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.name
                    Accessible.onPressAction: pin.launch()

                    function launch(): void {
                        Apps.launch(modelData);
                        root.screenState.launcher = false;
                    }

                    StateLayer {
                        radius: parent.radius
                        onClicked: pin.launch()
                    }
                }
            }
        }
    }

    function setSearchMode(prefix: string): void {
        search.text = prefix;
        search.cursorPosition = prefix.length;
        search.forceActiveFocus();
    }

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: pins.visible ? pins.bottom : modes.bottom
        anchors.topMargin: Tokens.spacing.large

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: Math.max(0, root.maxHeight - search.height - root.modeStripHeight - root.pinnedHeight - root.padding * 2 - Tokens.spacing.large)
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }
}
