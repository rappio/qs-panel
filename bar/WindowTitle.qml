import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick.Layouts
import qs.config

// Title of the focused window, shown only on the bar of its monitor.
Pill {
    id: root

    required property ShellScreen screen
    // Hyprland.activeToplevel stays null until the first focus event after
    // startup, so derive the focused window from the wayland handle instead.
    readonly property HyprlandToplevel toplevel: Hyprland.toplevels.values.find(t => t.wayland?.activated) ?? null
    readonly property bool mine: toplevel !== null && toplevel.monitor === Hyprland.monitorFor(screen)

    visible: mine && label.text !== ""

    readonly property string appId: toplevel?.wayland?.appId ?? ""

    RowLayout {
        spacing: 7

        MonoIcon {
            appId: root.appId
            implicitSize: 19
            tint: Theme.blue
            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(root.appId)?.icon ?? root.appId, "application-x-executable")
        }
        // Caps long titles (tighter on the narrower laptop screen); the
        // text elides inside it.
        BarText {
            id: label
            Layout.maximumWidth: root.screen.width < 2000 ? 240 : 420
            text: root.mine ? root.toplevel.title : ""
            color: Theme.blue
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
}
