import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

// Network panel: Wi-Fi, devices, saved profiles, VPN.
LazyLoader {
    active: Net.panelOpen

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
        implicitWidth: 440
        implicitHeight: 620
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-panel-network"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        // Click outside closes the panel.
        HyprlandFocusGrab {
            windows: [win]
            active: true
            onCleared: Net.panelOpen = false
        }

        readonly property int tab: Net.panelTab
        readonly property var tabs: ["Wi-Fi", "Devices", "Saved", "VPN"]

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.elevated

            Keys.onEscapePressed: Net.panelOpen = false
            focus: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // ── Header ──────────────────────────────────────────────
                RowLayout {
                    spacing: 8

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        Label {
                            text: "Network"
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            color: Net.portal || Net.activePortalMode ? Theme.yellow : Theme.fgMuted
                            text: {
                                const where = Net.wired ? "Wired" : Net.activeWifi ? Net.activeWifi.name : "Not connected";
                                return where + " · " + (Net.activePortalMode ? "Portal mode: plain DNS" : NetworkConnectivity.toString(Net.connectivity));
                            }
                        }
                    }

                    TextButton {
                        visible: Net.portal
                        primary: true
                        text: "Log in"
                        onClicked: Net.openPortal()
                    }
                    IconButton {
                        // Portal mode for the active profile (see Net.setPortalMode).
                        visible: Net.activeProfile !== null
                        icon: Net.activePortalMode ? "\u{f0fc6}" : "\u{f033e}" // lock-open-variant / lock
                        active: Net.activePortalMode
                        onClicked: Net.setPortalMode(Net.activeProfile.uuid, !Net.activePortalMode, Net.activeProfile.device)
                    }
                    IconButton {
                        icon: "\u{f001d}" // airplane
                        active: Net.airplane
                        onClicked: Net.setAirplane(!Net.airplane)
                    }
                    IconButton {
                        icon: "\u{f0450}" // refresh
                        onClicked: {
                            Net.refresh();
                            Networking.checkConnectivity();
                        }
                    }
                }

                // ── Tabs ────────────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 10
                    color: Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 3

                        Repeater {
                            model: win.tabs

                            Rectangle {
                                id: tabButton

                                required property string modelData
                                required property int index

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 8
                                color: win.tab === index ? Theme.elevated : "transparent"

                                Label {
                                    anchors.centerIn: parent
                                    text: tabButton.modelData
                                    color: win.tab === tabButton.index ? Theme.fg : Theme.fgMuted
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Net.panelTab = tabButton.index
                                }
                            }
                        }
                    }
                }

                // ── Pages ───────────────────────────────────────────────
                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: win.tab

                    WifiPage {}
                    DevicesPage {}
                    SavedPage {}
                    VpnPage {}
                }

                // ── Error line ──────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    visible: Net.lastError !== ""
                    implicitHeight: errorText.implicitHeight + 16
                    radius: 8
                    color: Qt.alpha(Theme.red, 0.15)

                    Label {
                        id: errorText
                        anchors.fill: parent
                        anchors.margins: 8
                        text: Net.lastError
                        color: Theme.red
                        wrapMode: Text.Wrap
                        elide: Text.ElideNone
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Net.lastError = ""
                    }
                }
            }
        }
    }
}
