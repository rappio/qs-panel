import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: root

    anchors {
        top: Theme.barOnTop
        bottom: !Theme.barOnTop
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    IdleInhibitor {
        window: root
        enabled: Idle.inhibited
    }

    Item {
        anchors.fill: parent
        anchors.margins: Theme.barMargin

        RowLayout {
            id: left
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing

            PowerButton {}
            Workspaces {
                screen: root.screen
            }
            WindowTitle {
                screen: root.screen
            }
            NightLight {}
            IdleInhibit {}
        }

        // Centred, unless a side group reaches the middle (narrow screens):
        // then it moves over just enough to stay clear, the right group
        // taking priority.
        RowLayout {
            id: center
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(left.x + left.width + Theme.spacing, Math.min((parent.width - width) / 2, right.x - width - Theme.spacing))
            spacing: Theme.spacing

            KeyboardLayout {}
        }

        RowLayout {
            id: right
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing

            ScreenSharing {}
            MicInUse {}
            BrightnessLevel {}
            Battery {}
            Cpu {}
            GpuStatus {}
            BluetoothStatus {}
            Network {}
            Volume {}
            Tray {
                window: root
            }
            Clock {}
            NotificationsButton {}
        }
    }
}
