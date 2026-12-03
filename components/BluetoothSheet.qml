pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    readonly property var sortedDevices: {
        const list = [...Bluetooth.devices.values].filter(d => d.paired || d.connected);
        list.sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
        return list.slice(0, 8);
    }

    implicitWidth: 340
    implicitHeight: Math.min(420, col.implicitHeight + Tokens.padding.large * 2)

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        // Header + Bluetooth Power Toggle
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MacCloseButton {
                buttonSize: 13
                onClicked: LucidiaState.bluetoothSheetOpen = false
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Tr.tr("Bluetooth")
                color: Colours.palette.m3onSurface
                font: Tokens.font.title.small
            }

            GlassRect {
                readonly property bool btOn: Bluetooth.defaultAdapter?.enabled ?? false
                implicitWidth: 46
                implicitHeight: 24
                radius: 12
                glassLevel: btOn ? 2 : 1
                color: btOn ? Qt.alpha(Colours.palette.m3primary, 0.35) : Colours.glass.cardSurface

                StyledText {
                    anchors.centerIn: parent
                    text: parent.btOn ? Tr.tr("On") : Tr.tr("Off")
                    color: parent.btOn ? Colours.palette.m3primary : Qt.alpha(Colours.palette.m3onSurface, 0.6)
                    font: Tokens.font.label.small
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: {
                        const adapter = Bluetooth.defaultAdapter;
                        if (adapter)
                            adapter.enabled = !adapter.enabled;
                    }
                }
            }
        }

        StyledText {
            visible: root.sortedDevices.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            text: Tr.tr("No paired Bluetooth devices")
            color: Qt.alpha(Colours.palette.m3onSurface, 0.55)
            font: Tokens.font.body.small
        }

        Repeater {
            model: root.sortedDevices

            GlassRect {
                id: devCard

                required property var modelData
                readonly property bool isConn: modelData?.connected ?? false

                Layout.fillWidth: true
                implicitHeight: 46
                radius: 23
                glassLevel: isConn ? 2 : 1
                color: isConn ? Qt.alpha(Colours.palette.m3primary, 0.28) : Colours.glass.cardSurface
                border.color: isConn ? Colours.glass.borderStrong : Colours.glass.borderSubtle

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10

                    MaterialIcon {
                        text: devCard.isConn ? "bluetooth_connected" : "bluetooth"
                        color: devCard.isConn ? Colours.palette.m3primary : Colours.palette.m3onSurface
                        fontStyle: Tokens.font.icon.medium
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: devCard.modelData?.name || "Device"
                            color: Colours.palette.m3onSurface
                            font: Tokens.font.label.large
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                if (!devCard.isConn)
                                    return Tr.tr("Paired · Click to connect");
                                const batt = devCard.modelData?.batteryAvailable ? ` · ${Math.round(devCard.modelData.battery * 100)}%` : "";
                                return Tr.tr("Connected") + batt;
                            }
                            color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }

                StateLayer {
                    radius: parent.radius
                    onClicked: {
                        if (devCard.modelData)
                            devCard.modelData.connected = !devCard.modelData.connected;
                    }
                }
            }
        }
    }
}
