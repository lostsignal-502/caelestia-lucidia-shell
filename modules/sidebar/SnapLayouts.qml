pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

ColumnLayout {
    id: root

    required property ScreenState screenState
    readonly property var target: screenState.snapTarget
    readonly property bool canSnap: !!target && (target.lastIpcObject?.grouped?.length ?? 0) < 2

    StyledText {
        Layout.fillWidth: true
        text: root.target?.title || Tr.tr("Select a window to snap")
        elide: Text.ElideRight
        font: Tokens.font.title.small
    }

    StyledText {
        Layout.fillWidth: true
        visible: !root.canSnap && !!root.target
        text: Tr.tr("Grouped windows need to be ungrouped first.")
        wrapMode: Text.WordWrap
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        uniformCellWidths: true

        Repeater {
            model: [
                { zone: "left", label: Tr.tr("Left half") },
                { zone: "right", label: Tr.tr("Right half") },
                { zone: "top-left", label: Tr.tr("Top left") },
                { zone: "top-right", label: Tr.tr("Top right") },
                { zone: "bottom-left", label: Tr.tr("Bottom left") },
                { zone: "bottom-right", label: Tr.tr("Bottom right") },
                { zone: "wide", label: Tr.tr("Wide left") },
                { zone: "narrow", label: Tr.tr("Narrow right") }
            ]

            TextButton {
                required property var modelData

                Layout.fillWidth: true
                text: modelData.label
                type: TextButton.Tonal
                disabled: !root.canSnap
                onClicked: {
                    Hypr.snapWindow(root.target, modelData.zone);
                    root.screenState.sidebar = false;
                }
            }
        }
    }

    IconTextButton {
        Layout.fillWidth: true
        icon: "grid_view"
        text: Tr.tr("Return to tiling")
        type: IconTextButton.Text
        visible: (root.target?.lastIpcObject?.floating ?? false) && !root.target?.lastIpcObject?.pinned
        onClicked: {
            Hypr.returnWindowToTiling(root.target);
            root.screenState.sidebar = false;
        }
    }

}
