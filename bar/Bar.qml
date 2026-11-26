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

        RowLayout {
            anchors.centerIn: parent
            spacing: Theme.spacing

            KeyboardLayout {}
        }

        RowLayout {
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
