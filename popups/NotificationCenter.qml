import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

// Notification history with Do Not Disturb and clear-all.
LazyLoader {
    active: Notifs.centerOpen

    PanelWindow {
        id: win

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

        anchors {
            right: true
            top: Theme.barOnTop
            bottom: !Theme.barOnTop
        }
        margins {
            right: 8
            top: 8
            bottom: 8
        }
        implicitWidth: 420
        implicitHeight: 620
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-panel-notification-center"

        HyprlandFocusGrab {
            windows: [win]
            active: true
            onCleared: Notifs.centerOpen = false
        }

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.elevated

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                RowLayout {
                    spacing: 8

                    Label {
                        Layout.fillWidth: true
                        text: "Notifications"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Label {
                        text: "Do Not Disturb"
                        color: Theme.fgMuted
                    }
                    Toggle {
                        checked: Notifs.dnd
                        onToggled: value => Notifs.dnd = value
                    }
                    TextButton {
                        text: "Clear"
                        enabled: Notifs.list.length > 0
                        onClicked: Notifs.clearAll()
                    }
                }

                // Muted apps; click one to unmute it.
                Flow {
                    visible: Settings.data.mutedApps.length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Label {
                        height: 30
                        verticalAlignment: Text.AlignVCenter
                        text: "Muted:"
                        color: Theme.fgMuted
                    }
                    Repeater {
                        model: Settings.data.mutedApps

                        TextButton {
                            required property string modelData
                            text: modelData + "  \u{f0156}" // close
                            onClicked: Notifs.setMuted(modelData, false)
                        }
                    }
                }

                Label {
                    visible: Notifs.list.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "No notifications"
                    color: Theme.fgMuted
                }

                ListView {
                    visible: Notifs.list.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: Notifs.list

                    delegate: NotificationCard {
                        required property var modelData
                        notification: modelData
                        width: ListView.view.width
                    }
                }
            }
        }
    }
}
