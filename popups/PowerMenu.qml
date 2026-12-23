import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

// Displays (opens the Displays popup), lock / suspend / logout / reboot /
// power off. Destructive entries need a second click to confirm.
LazyLoader {
    active: Power.menuOpen

    PanelWindow {
        id: win

        property string armed: ""
        readonly property var entries: [
            { action: "displays", icon: "\u{f0379}", label: "Displays", confirm: false },
            { action: "lock", icon: "\u{f033e}", label: "Lock", confirm: false },
            { action: "suspend", icon: "\u{f04b2}", label: "Suspend", confirm: false },
            { action: "logout", icon: "\u{f0343}", label: "Log out", confirm: true },
            { action: "reboot", icon: "\u{f0709}", label: "Reboot", confirm: true },
            { action: "poweroff", icon: "\u{f0425}", label: "Power off", confirm: true }
        ]

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

        anchors {
            left: true
            top: Theme.barOnTop
            bottom: !Theme.barOnTop
        }
        margins {
            left: 8
            top: 8
            bottom: 8
        }
        implicitWidth: 220
        implicitHeight: column.implicitHeight + 20
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-panel-power"

        HyprlandFocusGrab {
            windows: [win]
            active: true
            onCleared: Power.menuOpen = false
        }

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.elevated

            ColumnLayout {
                id: column

                x: 10
                y: 10
                width: parent.width - 20
                spacing: 4

                Repeater {
                    model: win.entries

                    Rectangle {
                        id: entry

                        required property var modelData
                        readonly property bool armed: win.armed === modelData.action

                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 10
                        color: armed ? Qt.alpha(Theme.red, 0.2) : area.containsMouse ? Theme.elevated : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            Glyph {
                                text: entry.modelData.icon
                                color: entry.armed ? Theme.red : Theme.fg
                            }
                            Label {
                                Layout.fillWidth: true
                                text: entry.armed ? "Click again to confirm" : entry.modelData.label
                                color: entry.armed ? Theme.red : Theme.fg
                            }
                        }

                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (entry.modelData.confirm && !entry.armed)
                                    win.armed = entry.modelData.action;
                                else
                                    Power.run(entry.modelData.action);
                            }
                        }
                    }
                }
            }
        }
    }
}
