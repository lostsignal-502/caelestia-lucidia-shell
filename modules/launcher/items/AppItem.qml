import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property DesktopEntry modelData
    required property ScreenState screenState

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            Apps.launch(root.modelData);
            root.screenState.launcher = false;
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.margins: Tokens.padding.small

        IconImage {
            id: icon

            asynchronous: true
            source: Quickshell.iconPath(root.modelData?.icon, "image-missing")
            implicitSize: parent.height * 0.8

            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            anchors.left: icon.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.verticalCenter: icon.verticalCenter

            implicitWidth: parent.width - icon.width - favouriteIcon.width
            implicitHeight: name.implicitHeight + comment.implicitHeight

            StyledText {
                id: name

                width: comment.width
                elide: Text.ElideRight
                text: root.modelData?.name ?? ""
                font: Tokens.font.body.medium
            }

            StyledText {
                id: comment

                text: (root.modelData?.comment || root.modelData?.genericName || root.modelData?.name) ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.m3outline

                elide: Text.ElideRight
                width: Math.max(0, configuredFavourite.x - icon.x - icon.width - Tokens.spacing.medium)

                anchors.top: name.bottom
            }
        }

        MaterialIcon {
            id: configuredFavourite

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: favouriteIcon.left
            visible: Strings.testRegexList(GlobalConfig.launcher.favouriteApps, root.modelData.id)
            text: "favorite"
            fill: 1
            color: Colours.palette.m3primary
        }

        IconButton {
            id: favouriteIcon

            readonly property bool pinned: Apps.isPinned(root.modelData.id)

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            icon: "keep"
            type: pinned ? IconButton.Tonal : IconButton.Text
            disabled: !pinned && Apps.pinsFull
            Accessible.name: pinned ? Tr.tr("Unpin %1").arg(root.modelData.name) : Tr.tr("Pin %1").arg(root.modelData.name)
            onClicked: Apps.togglePin(root.modelData.id)
        }
    }
}
