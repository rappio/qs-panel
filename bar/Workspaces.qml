import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.config

// Workspaces of one monitor, each with the icons of its windows.
Pill {
    id: root

    required property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    RowLayout {
        spacing: Theme.spacing

        Repeater {
            model: Hyprland.workspaces.values.filter(ws => ws.id > 0 && ws.monitor === root.monitor)

            WrapperMouseArea {
                id: entry

                required property HyprlandWorkspace modelData

                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.activate()

                RowLayout {
                    spacing: 4

                    BarText {
                        text: entry.modelData.name
                        font.bold: entry.modelData.active
                        color: entry.modelData.urgent ? Theme.red : entry.modelData.active ? Theme.primary : Theme.fgMuted
                    }

                    Repeater {
                        model: entry.modelData.toplevels

                        IconImage {
                            required property HyprlandToplevel modelData
                            readonly property string appId: modelData.wayland?.appId ?? ""

                            implicitSize: Math.round(Theme.fontSize * 1.2)
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(appId)?.icon ?? appId, "application-x-executable")
                            opacity: entry.modelData.active ? 1 : 0.6
                        }
                    }
                }
            }
        }
    }
}
