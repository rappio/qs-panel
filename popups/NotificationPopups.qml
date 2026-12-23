import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.config
import qs.services

// Live notification popups, bottom-right of the focused monitor.
LazyLoader {
    id: root

    active: Notifs.popups.length > 0

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

        anchors {
            right: true
            bottom: true
        }
        margins {
            right: 8
            bottom: 8
        }
        implicitWidth: 380
        implicitHeight: Math.max(1, column.implicitHeight)
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-panel-notifications"

        ColumnLayout {
            id: column

            width: parent.width
            spacing: 8

            Repeater {
                model: Notifs.popups

                NotificationCard {
                    id: card

                    required property var modelData

                    notification: modelData
                    Layout.fillWidth: true
                    color: Theme.bg

                    // Critical notifications stay until dismissed.
                    // expireTimeout is the sender's value in milliseconds (notify-send -t);
                    // -1 means "server default".
                    Timer {
                        running: card.modelData.urgency !== NotificationUrgency.Critical
                        interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 6000
                        onTriggered: Notifs.hidePopup(card.modelData)
                    }
                }
            }
        }
    }
}
