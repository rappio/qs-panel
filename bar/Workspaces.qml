import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.config

// Workspaces of one monitor as segments of one pill, each with the icons of
// its windows; the active one is filled.
Pill {
    id: root

    required property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    leftMargin: 0
    rightMargin: 0

    RowLayout {
        spacing: 0

        Repeater {
            model: Hyprland.workspaces.values.filter(ws => ws.id > 0 && ws.monitor === root.monitor)

            Rectangle {
                id: entry

                required property HyprlandWorkspace modelData
                readonly property color ink: modelData.active ? Theme.bg : modelData.urgent ? Theme.red : Theme.fg

                Layout.fillHeight: true
                implicitWidth: row.implicitWidth + 18
                radius: Theme.barRadius
                color: modelData.active ? Theme.primary : area.containsMouse ? Theme.barPillActive : "transparent"

                RowLayout {
                    id: row

                    anchors.centerIn: parent
                    spacing: 5

                    BarText {
                        text: entry.modelData.name
                        font.weight: Font.Bold
                        font.pixelSize: Theme.barFontSize + 1
                        color: entry.ink
                    }

                    Repeater {
                        model: entry.modelData.toplevels

                        MonoIcon {
                            required property HyprlandToplevel modelData
                            appId: modelData.wayland?.appId ?? ""

                            implicitSize: 17
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(appId)?.icon ?? appId, "application-x-executable")
                            tint: entry.ink
                        }
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: entry.modelData.activate()
                }
            }
        }
    }
}
