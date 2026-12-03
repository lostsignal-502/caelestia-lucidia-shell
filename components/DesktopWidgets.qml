pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    visible: LucidiaState.desktopWidgetsEnabled
    anchors.fill: parent

    // Draggable Floating Liquid Glass Weather + Clock Widget
    GlassRect {
        id: weatherWidget

        x: 36
        y: 88
        implicitWidth: 220
        implicitHeight: wCol.implicitHeight + 28
        radius: Tokens.rounding.extraLarge
        glassLevel: 2

        ColumnLayout {
            id: wCol

            anchors.fill: parent
            anchors.margins: 14
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                MaterialIcon {
                    text: Weather.icon || "partly_cloudy_day"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.large
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Weather.temp || "--°"
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.headline.small
                }
            }

            StyledText {
                text: Weather.description || Tr.tr("Lucidia Desktop")
                color: Qt.alpha(Colours.palette.m3onSurface, 0.72)
                font: Tokens.font.body.small
            }

            StyledText {
                text: Time.format("dddd, d MMMM")
                color: Qt.alpha(Colours.palette.m3onSurface, 0.55)
                font: Tokens.font.label.small
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: weatherWidget
            drag.minimumX: 16
            drag.maximumX: root.width - weatherWidget.width - 16
            drag.minimumY: 64
            drag.maximumY: root.height - weatherWidget.height - 64
        }
    }

    // Draggable Floating Liquid Glass Screen-Time Widget
    GlassRect {
        id: usageWidget

        x: 36
        y: 230
        visible: LucidiaState.topApps.length > 0
        implicitWidth: 220
        implicitHeight: uCol.implicitHeight + 28
        radius: Tokens.rounding.extraLarge
        glassLevel: 2

        ColumnLayout {
            id: uCol

            anchors.fill: parent
            anchors.margins: 14
            spacing: 6

            StyledText {
                text: Tr.tr("Screen Time Today")
                color: Colours.palette.m3primary
                font: Tokens.font.label.large
            }

            Repeater {
                model: LucidiaState.topApps.slice(0, 3)

                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        text: modelData.name
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        text: LucidiaState.formatDuration(modelData.seconds)
                        color: Qt.alpha(Colours.palette.m3onSurface, 0.65)
                        font: Tokens.font.mono.small
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: usageWidget
            drag.minimumX: 16
            drag.maximumX: root.width - usageWidget.width - 16
            drag.minimumY: 64
            drag.maximumY: root.height - usageWidget.height - 64
        }
    }
}
