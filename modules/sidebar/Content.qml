import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property Props props
    required property ScreenState screenState

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        GlassRect {
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.large
            glassLevel: 2

            RowLayout {
                id: headerRow

                anchors.fill: parent
                anchors.leftMargin: Tokens.padding.large
                anchors.rightMargin: Tokens.padding.large
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: root.screenState.sidebarPage === 0 ? Tr.tr("Notifications") : root.screenState.quickToolsPage === 4 ? Tr.tr("Quick links") : Tr.tr("Quick tools")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.small
                }

                IconButton {
                    icon: root.screenState.sidebarPage === 0 ? "widgets" : "notifications"
                    type: IconButton.Text
                    Accessible.name: root.screenState.sidebarPage === 0 ? Tr.tr("Show quick tools") : Tr.tr("Show notifications")
                    onClicked: {
                        if (root.screenState.sidebarPage === 0)
                            root.screenState.openQuickTools(0);
                        else
                            root.screenState.sidebarPage = 0;
                    }
                }

                IconButton {
                    visible: root.screenState.sidebarPage === 0
                    icon: Notifs.timedQuiet ? "notifications_paused" : "snooze"
                    type: Notifs.timedQuiet ? IconButton.Tonal : IconButton.Text
                    Accessible.name: Notifs.timedQuiet ? Tr.tr("End notification pause") : Tr.tr("Pause notification popups for 30 minutes")
                    onClicked: {
                        if (Notifs.timedQuiet)
                            Notifs.resumePopups();
                        else
                            Notifs.pausePopups();
                    }
                }

                IconButton {
                    visible: root.screenState.sidebarPage === 0
                    icon: "clear_all"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Clear all notifications")
                    enabled: Notifs.notClosed.length > 0
                    onClicked: {
                        for (const notification of Notifs.notClosed.slice())
                            notification.close();
                    }
                }

                IconButton {
                    icon: "close"
                    type: IconButton.Text
                    Accessible.name: Tr.tr("Close notifications")
                    onClicked: root.screenState.sidebar = false
                }
            }
        }

        // Sculpted Liquid Glass Notification Capsule
        GlassRect {
            Layout.fillWidth: true
            Layout.fillHeight: true

            radius: Tokens.rounding.extraLarge
            glassLevel: 1

            QuickTools {
                anchors.fill: parent
                visible: root.screenState.sidebarPage === 1
                screenState: root.screenState
            }

            NotifDock {
                visible: root.screenState.sidebarPage === 0
                objectName: "sidebarNotifications"

                props: root.props
                screenState: root.screenState
            }
        }
    }
}
