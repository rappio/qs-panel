import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config

// Status-notifier icons. Left: activate. Middle: secondary. Right: menu.
Pill {
    id: root

    required property var window

    visible: SystemTray.items.values.length > 0

    RowLayout {
        spacing: 8

        Repeater {
            model: SystemTray.items

            MouseArea {
                id: entry

                required property SystemTrayItem modelData

                implicitWidth: 16
                implicitHeight: 16
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                function menu(): void {
                    if (!modelData.hasMenu)
                        return;
                    const p = entry.mapToItem(null, 0, Theme.barOnTop ? entry.height + 6 : -6);
                    modelData.display(root.window, p.x, p.y);
                }

                onClicked: event => {
                    if (event.button === Qt.RightButton || modelData.onlyMenu)
                        menu();
                    else if (event.button === Qt.MiddleButton)
                        modelData.secondaryActivate();
                    else
                        modelData.activate();
                }

                IconImage {
                    anchors.fill: parent
                    source: entry.modelData.icon
                }
            }
        }
    }
}
