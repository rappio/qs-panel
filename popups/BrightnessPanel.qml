import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.ui

PopupPanel {
    name: "brightness"
    panelWidth: 360

    content: ColumnLayout {
        spacing: 12

        Label {
            text: "Brightness"
            font.pixelSize: 16
            font.bold: true
        }

        Repeater {
            model: Brightness.devices

            ColumnLayout {
                id: row

                required property var modelData

                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Label {
                        Layout.fillWidth: true
                        text: Brightness.label(row.modelData.name)
                        color: Theme.fgMuted
                    }
                    Label {
                        text: Math.round(slider.shown * 100) + "%"
                    }
                }
                RowLayout {
                    spacing: 10

                    Glyph {
                        text: "\u{f00df}" // brightness_6
                        color: Theme.primary
                    }
                    Slider {
                        id: slider
                        Layout.fillWidth: true
                        value: row.modelData.fraction
                        step: 0.01
                        onMoved: value => Brightness.set(row.modelData.name, value)
                    }
                }
            }
        }
    }
}
