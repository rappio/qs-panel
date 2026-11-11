import QtQuick
import Quickshell
import Quickshell.Hyprland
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

    // The wrapper sizes itself from this item's implicit width, which caps
    // long titles; the text then elides inside it.
    Item {
        implicitWidth: Math.min(label.implicitWidth, 420)
        implicitHeight: label.implicitHeight

        BarText {
            id: label
            anchors.fill: parent
            text: root.mine ? root.toplevel.title : ""
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
}
