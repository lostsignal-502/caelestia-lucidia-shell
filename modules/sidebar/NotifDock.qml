pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.effects
import qs.services
import qs.utils

Item {
    id: root

    required property Props props
    required property ScreenState screenState
    readonly property var appNames: [...new Set([...Notifs.notClosed.map(n => n.appName), ...Notifs.mutedApps])].sort((a, b) => a.localeCompare(b))
    property string appFilter
    readonly property var matchingNotifs: appFilter ? Notifs.notClosed.filter(n => n.appName === appFilter) : Notifs.notClosed
    readonly property int notifCount: matchingNotifs.length

    onAppNamesChanged: {
        if (appFilter && !appNames.includes(appFilter))
            appFilter = "";
    }

    anchors.fill: parent
    anchors.margins: Tokens.padding.medium

    Component.onCompleted: Notifs.list.forEach(n => n.popup = false)

    Item {
        id: title

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.extraSmall

        implicitHeight: Math.max(count.implicitHeight, titleText.implicitHeight)

        StyledText {
            id: count

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.notifCount > 0 ? 0 : -width - titleText.anchors.leftMargin
            opacity: root.notifCount > 0 ? 1 : 0

            text: root.notifCount
            color: Colours.palette.m3outline
            font: Tokens.font.label.large

            Behavior on anchors.leftMargin {
                Anim {}
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        StyledText {
            id: titleText

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: count.right
            anchors.right: parent.right
            anchors.leftMargin: Tokens.spacing.extraSmall

            // TRANSLATORS: the count itself is rendered separately, immediately to the left
            text: root.notifCount > 0 ? Tr.trCtxN("notification", "notifications", root.notifCount, "notification count label, number shown separately") : Tr.tr("Notifications")
            color: Colours.palette.m3outline
            font: Tokens.font.label.large
            elide: Text.ElideRight
        }
    }

    RowLayout {
        id: filter

        anchors.top: title.bottom
        anchors.topMargin: Tokens.spacing.small
        anchors.left: title.left
        anchors.right: title.right
        visible: root.appNames.length > 0

        Controls.ComboBox {
            Layout.fillWidth: true
            model: [Tr.tr("All apps"), ...root.appNames]
            textRole: ""
            currentIndex: root.appFilter ? root.appNames.indexOf(root.appFilter) + 1 : 0
            Accessible.name: Tr.tr("Filter notifications by app")
            onActivated: index => root.appFilter = index > 0 ? root.appNames[index - 1] : ""
        }

        IconButton {
            readonly property bool muted: Notifs.mutedApps.includes(root.appFilter)

            visible: root.appFilter !== ""
            icon: muted ? "notifications_off" : "notifications_active"
            type: muted ? IconButton.Tonal : IconButton.Text
            Accessible.name: muted ? Tr.tr("Unmute %1").arg(root.appFilter) : Tr.tr("Mute popups from %1").arg(root.appFilter)
            onClicked: Notifs.setAppMuted(root.appFilter, !muted)
        }
    }

    ClipRect {
        id: clipRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: filter.visible ? filter.bottom : title.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: Tokens.spacing.medium

        radius: Tokens.rounding.medium
        color: "transparent"

        Loader {
            asynchronous: true
            anchors.centerIn: parent
            active: opacity > 0
            opacity: root.notifCount > 0 ? 0 : 1

            sourceComponent: ColumnLayout {
                spacing: Tokens.spacing.extraLarge

                Image {
                    asynchronous: true
                    source: Paths.absolutePath(Config.paths.noNotifsPic)
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: clipRect.width * 0.8 * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1)

                    layer.enabled: true
                    layer.effect: Colouriser {
                        colorizationColor: Colours.palette.m3outlineVariant
                        brightness: 1
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.tr("All up to date!")
                    color: Colours.palette.m3outlineVariant
                    font: Tokens.font.headline.builders.small.width(90).build()
                }
            }

            Behavior on opacity {
                Anim {
                    type: Anim.StandardExtraLarge
                }
            }
        }

        StyledFlickable {
            id: view

            anchors.fill: parent

            flickableDirection: Flickable.VerticalFlick
            contentWidth: width
            contentHeight: notifList.implicitHeight

            StyledScrollBar.vertical: StyledScrollBar {
                flickable: view
            }

            NotifDockList {
                id: notifList

                props: root.props
                screenState: root.screenState
                container: view
                appFilter: root.appFilter
            }
        }
    }

    Timer {
        id: clearTimer

        property string targetApp

        repeat: true
        triggeredOnStart: true
        interval: Math.max(15, Math.min(80, 69.8 - 12.3 * Math.log(root.matchingNotifs.length)))
        onTriggered: {
            const pending = targetApp ? Notifs.notClosed.filter(n => n.appName === targetApp) : Notifs.notClosed;
            const first = pending[0];
            if (!first) {
                stop();
                return;
            }

            const appName = first.appName;
            let cleared = 0;
            for (const n of pending.filter(n => n.appName === appName)) {
                n.close();
                cleared++;
                if (cleared > 30) {
                    interval = 5;
                    return;
                }
            }
        }
    }

    Loader {
        asynchronous: true
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.medium

        scale: root.notifCount > 0 ? 1 : 0.5
        opacity: root.notifCount > 0 ? 1 : 0
        active: opacity > 0

        sourceComponent: IconButton {
            id: clearBtn

            icon: "clear_all"
            font: Tokens.font.icon.large
            Accessible.name: root.appFilter ? Tr.tr("Clear notifications from %1").arg(root.appFilter) : Tr.tr("Clear all notifications")
            onClicked: {
                clearTimer.targetApp = root.appFilter;
                clearTimer.restart();
            }

            Elevation {
                anchors.fill: parent
                radius: parent.radius
                z: -1
                level: clearBtn.stateLayer.containsMouse ? 4 : 3
            }
        }

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
