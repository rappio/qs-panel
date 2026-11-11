import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// A bar popup: opens while `Popups.current === name`, sits next to the bar on
// the focused monitor, sizes itself to its content and closes on outside click.
Scope {
    id: root

    required property string name
    property string side: "right" // "left" | "right"
    property int panelWidth: 420
    property Component content

    LazyLoader {
        active: Popups.current === root.name

        PanelWindow {
            id: win

            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

            anchors {
                left: root.side === "left"
                right: root.side === "right"
                top: Theme.barOnTop
                bottom: !Theme.barOnTop
            }
            margins {
                left: 8
                right: 8
                top: 8
                bottom: 8
            }
            implicitWidth: root.panelWidth
            implicitHeight: Math.min((loader.item?.implicitHeight ?? 0) + 28, (screen?.height ?? 900) - 80)
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "qs-panel-" + root.name
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            HyprlandFocusGrab {
                windows: [win]
                active: true
                onCleared: if (Popups.current === root.name) Popups.close()
            }

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Theme.bg
                border.width: 1
                border.color: Theme.elevated
                clip: true

                Loader {
                    id: loader
                    anchors.fill: parent
                    anchors.margins: 14
                    sourceComponent: root.content
                }
            }
        }
    }
}
