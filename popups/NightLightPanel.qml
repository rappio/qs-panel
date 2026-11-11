import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.ui

PopupPanel {
    name: "nightlight"
    side: "left"
    panelWidth: 400

    content: ColumnLayout {
        id: root

        readonly property var cfg: Settings.data

        spacing: 12

        RowLayout {
            Label {
                Layout.fillWidth: true
                text: "Night light"
                font.pixelSize: 16
                font.bold: true
            }
            Label {
                text: Sunset.active ? "Active now" : Sunset.enabled ? "Waiting until " + Sunset.format(Sunset.fromMinutes) : "Off"
                color: Sunset.active ? Theme.yellow : Theme.fgMuted
            }
        }

        Segmented {
            Layout.fillWidth: true
            value: Sunset.mode
            options: [
                { value: "off", label: "Off" },
                { value: "on", label: "Always" },
                { value: "schedule", label: "Hours" },
                { value: "sun", label: "Sunset" }
            ]
            onPicked: value => Sunset.setMode(value)
        }

        // Hours mode: fixed start and end.
        RowLayout {
            visible: Sunset.mode === "schedule"
            spacing: 8

            Label {
                text: "From"
                color: Theme.fgMuted
            }
            Field {
                Layout.fillWidth: true
                text: root.cfg.sunsetFrom
                placeholder: "20:00"
                onAccepted: root.cfg.sunsetFrom = Sunset.format(Sunset.parse(text))
                onTextChanged: if (/^\d{1,2}:\d{2}$/.test(text)) root.cfg.sunsetFrom = Sunset.format(Sunset.parse(text))
            }
            Label {
                text: "to"
                color: Theme.fgMuted
            }
            Field {
                Layout.fillWidth: true
                text: root.cfg.sunsetTo
                placeholder: "07:00"
                onTextChanged: if (/^\d{1,2}:\d{2}$/.test(text)) root.cfg.sunsetTo = Sunset.format(Sunset.parse(text))
            }
        }

        // Sunset mode: follows the sun at the configured position.
        ColumnLayout {
            visible: Sunset.mode === "sun"
            spacing: 6

            Label {
                text: Sunset.sun ? "Today: on at " + Sunset.format(Sunset.sun[1]) + " (sunset), off at " + Sunset.format(Sunset.sun[0]) + " (sunrise)" : "The sun does not rise or set here today"
                color: Theme.fgMuted
            }
            RowLayout {
                spacing: 8

                Label {
                    text: "Lat"
                    color: Theme.fgMuted
                }
                Field {
                    Layout.fillWidth: true
                    text: String(root.cfg.latitude)
                    onTextChanged: {
                        const v = parseFloat(text);
                        if (!isNaN(v) && Math.abs(v) <= 90 && v !== root.cfg.latitude)
                            root.cfg.latitude = v;
                    }
                }
                Label {
                    text: "Lon"
                    color: Theme.fgMuted
                }
                Field {
                    Layout.fillWidth: true
                    text: String(root.cfg.longitude)
                    onTextChanged: {
                        const v = parseFloat(text);
                        if (!isNaN(v) && Math.abs(v) <= 180 && v !== root.cfg.longitude)
                            root.cfg.longitude = v;
                    }
                }
            }
        }

        ColumnLayout {
            spacing: 2
            opacity: Sunset.enabled ? 1 : 0.5

            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: "Colour temperature"
                    color: Theme.fgMuted
                }
                Label {
                    text: Math.round(temperature.shown) + " K"
                }
            }
            Slider {
                id: temperature
                Layout.fillWidth: true
                from: 1500
                to: 6500
                step: 100
                fill: Theme.yellow
                value: root.cfg.sunsetTemperature
                onMoved: value => root.cfg.sunsetTemperature = Math.round(value)
            }

            RowLayout {
                Layout.topMargin: 8
                Label {
                    Layout.fillWidth: true
                    text: "Brightness (gamma)"
                    color: Theme.fgMuted
                }
                Label {
                    text: Math.round(gamma.shown) + "%"
                }
            }
            Slider {
                id: gamma
                Layout.fillWidth: true
                from: 40
                to: 100
                step: 1
                fill: Theme.yellow
                value: root.cfg.sunsetGamma
                onMoved: value => root.cfg.sunsetGamma = Math.round(value)
            }
        }
    }
}
