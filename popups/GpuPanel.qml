import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.ui

// Discrete GPU: power state, cardwire mode, load and what is keeping it awake.
PopupPanel {
    name: "gpu"
    panelWidth: 380

    content: ColumnLayout {
        id: root

        spacing: 10

        Component.onCompleted: Gpu.detailsOpen = true
        Component.onDestruction: Gpu.detailsOpen = false

        RowLayout {
            Label {
                Layout.fillWidth: true
                text: "Graphics"
                font.pixelSize: 16
                font.bold: true
            }
            Label {
                text: Gpu.awake ? "Awake" : "Powered down"
                color: Gpu.awake ? Theme.yellow : Theme.green
                font.bold: true
            }
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Theme.fgMuted
            text: [Gpu.name, Gpu.mode !== "" ? Gpu.mode + " mode" : ""].filter(s => s !== "").join(" · ")
            visible: text !== ""
        }

        GridLayout {
            visible: Gpu.awake && Gpu.temp > 0
            columns: 2
            columnSpacing: 16
            rowSpacing: 4

            Label {
                text: "Temperature"
                color: Theme.fgMuted
            }
            Label {
                text: Gpu.temp + "°C"
                color: Gpu.temp >= 85 ? Theme.red : Gpu.temp >= 75 ? Theme.yellow : Theme.fg
            }
            Label {
                text: "Load"
                color: Theme.fgMuted
            }
            Label {
                text: Gpu.utilization + "%"
            }
            Label {
                text: "Memory"
                color: Theme.fgMuted
            }
            Label {
                text: Gpu.memory
            }
        }

        SectionTitle {
            text: "In use by"
            Layout.topMargin: 4
        }
        Label {
            visible: Gpu.holders.length === 0
            text: "Nothing"
            color: Theme.fgMuted
        }
        Repeater {
            model: Gpu.holders

            ColumnLayout {
                id: holder

                required property var modelData

                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: holder.modelData.users.join(", ")
                    wrapMode: Text.WordWrap
                }
                Label {
                    text: holder.modelData.node
                    color: Theme.fgMuted
                    font.pixelSize: Theme.fontSize - 2
                }
            }
        }
    }
}
