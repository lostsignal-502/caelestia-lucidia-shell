import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    required property Props props
    required property ScreenState screenState

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        // Sculpted macOS Liquid Glass Sidebar Header with traffic-light controls
        GlassRect {
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.full
            glassLevel: 2

            RowLayout {
                id: headerRow

                anchors.fill: parent
                anchors.leftMargin: Tokens.padding.large
                anchors.rightMargin: Tokens.padding.large
                spacing: Tokens.spacing.small

                // macOS Traffic-Light Controls (Red = close sidebar, Amber = clear notifications)
                MacCloseButton {
                    buttonSize: 14
                    onClicked: root.screenState.sidebar = false
                }

                MacCloseButton {
                    buttonSize: 14
                    baseColor: "#FEBC2E"
                    pressedColor: "#D89E24"
                    glyphColor: "#5C3D00"
                    onClicked: {
                        for (const n of Notifs.list.slice())
                            n.close();
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("Notifications")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.small
                }

                // Visual balance spacer matching the traffic lights
                Item {
                    implicitWidth: 36
                    implicitHeight: 1
                }
            }
        }

        // Sculpted Liquid Glass Notification Capsule
        GlassRect {
            Layout.fillWidth: true
            Layout.fillHeight: true

            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            NotifDock {
                objectName: "sidebarNotifications"

                props: root.props
                screenState: root.screenState
            }
        }
    }
}
