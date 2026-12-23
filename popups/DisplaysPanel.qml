import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.ui

// Monitors: layout (laptop only / external only / extend / mirror), and per
// monitor on/off, resolution, refresh rate, scale, rotation and adaptive sync.
// Every change is live at once and reverts after a countdown unless kept.
// Opened from the power menu; `qs -c panel ipc call popup toggle displays`.
PopupPanel {
    name: "displays"
    side: "left"
    panelWidth: 470

    content: Flickable {
        implicitHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Component.onCompleted: Displays.refresh()

        ColumnLayout {
            id: column

            width: parent.width
            spacing: 10

            Label {
                Layout.fillWidth: true
                text: "Displays"
                font.pixelSize: 16
                font.bold: true
            }

            // Pending change: keep or revert.
            Rectangle {
                visible: Displays.pending
                Layout.fillWidth: true
                implicitHeight: pendingRow.implicitHeight + 20
                radius: 10
                color: Qt.alpha(Theme.yellow, 0.15)
                border.width: 1
                border.color: Qt.alpha(Theme.yellow, 0.5)

                RowLayout {
                    id: pendingRow

                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Label {
                            Layout.fillWidth: true
                            text: "Keep these display settings?"
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            text: "Reverting in " + Displays.countdown + " s"
                            color: Theme.yellow
                        }
                    }
                    TextButton {
                        text: "Revert"
                        onClicked: Displays.revert()
                    }
                    TextButton {
                        text: "Keep"
                        primary: true
                        onClicked: Displays.keep()
                    }
                }
            }

            // Layout, when an external monitor is connected.
            SectionTitle {
                visible: Displays.externals.length > 0
                text: "Layout"
            }
            Segmented {
                visible: Displays.externals.length > 0
                Layout.fillWidth: true
                value: Displays.layout
                options: [
                    { value: "laptop", label: "Laptop only" },
                    { value: "external", label: "External only" },
                    { value: "extend", label: "Extend" },
                    { value: "mirror", label: "Mirror" }
                ]
                onPicked: value => Displays.setLayout(value)
            }
            RowLayout {
                visible: Displays.externals.length > 0 && Displays.layout === "extend"
                Layout.fillWidth: true
                spacing: 10

                Label {
                    text: "Laptop screen"
                    color: Theme.fgMuted
                }
                Segmented {
                    Layout.fillWidth: true
                    value: Displays.prefs.laptop
                    options: [
                        { value: "left", label: "Left" },
                        { value: "right", label: "Right" }
                    ]
                    onPicked: value => Displays.setLaptopSide(value)
                }
            }
            Label {
                visible: Displays.externals.length > 0 && Displays.layout === "mirror"
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Theme.fgMuted
                text: "External monitors show the laptop screen."
            }

            SectionTitle {
                text: "Screens"
                Layout.topMargin: 4
            }

            Repeater {
                model: Displays.monitors

                MonitorCard {
                    required property var modelData
                    monitor: modelData
                    Layout.fillWidth: true
                }
            }
        }
    }

    component MonitorCard: Rectangle {
        id: card

        property var monitor
        readonly property bool isInternal: monitor.name === Displays.internalName
        readonly property bool on: !monitor.disabled
        readonly property bool mirroring: on && monitor.mirrorOf !== "none" && monitor.mirrorOf !== ""
        readonly property var mp: Displays.monitorPrefs(monitor)
        readonly property var modes: Displays.modes(monitor)
        // the mode list entry closest to what the monitor runs now
        readonly property var currentMode: {
            let best = null;
            for (const m of modes)
                if (m.width === monitor.width && m.height === monitor.height
                    && (!best || Math.abs(m.rate - monitor.refreshRate) < Math.abs(best.rate - monitor.refreshRate)))
                    best = m;
            return best;
        }
        readonly property var resolutions: {
            const out = [];
            for (const m of modes) {
                const v = m.width + "x" + m.height;
                if (!out.some(o => o.value === v))
                    out.push({ value: v, label: m.width + " × " + m.height });
            }
            return out;
        }
        readonly property var rates: modes.filter(m => m.width === monitor.width && m.height === monitor.height)
            .map(m => ({ value: m.mode, label: (Math.round(m.rate * 100) / 100) + " Hz" }))
        readonly property var scales: {
            const list = [1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3];
            const cur = Math.round(monitor.scale * 100) / 100;
            if (!list.some(s => Math.abs(s - cur) < 0.01))
                list.push(cur);
            return list.sort((a, b) => a - b).map(s => ({ value: s, label: Math.round(s * 100) + " %" }));
        }
        readonly property real currentScale: {
            let best = scales[0]?.value ?? 1;
            for (const s of scales)
                if (Math.abs(s.value - monitor.scale) < Math.abs(best - monitor.scale))
                    best = s.value;
            return best;
        }

        implicitHeight: body.implicitHeight + 24
        radius: 10
        color: Theme.surface

        ColumnLayout {
            id: body

            x: 12
            y: 12
            width: parent.width - 24
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Glyph {
                    text: card.isInternal ? "\u{f0322}" : "\u{f0379}" // laptop / monitor
                    color: card.on ? Theme.primary : Theme.fgMuted
                    font.pixelSize: 20
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Label {
                        Layout.fillWidth: true
                        text: card.isInternal ? "Laptop screen" : (card.monitor.model || card.monitor.description)
                        font.bold: true
                    }
                    Label {
                        Layout.fillWidth: true
                        color: Theme.fgMuted
                        font.pixelSize: Theme.fontSize - 1
                        text: {
                            const parts = [card.monitor.name];
                            if (card.mirroring)
                                parts.push("mirroring");
                            else if (card.on)
                                parts.push(card.monitor.width + "×" + card.monitor.height,
                                    Math.round(card.monitor.refreshRate) + " Hz",
                                    Math.round(card.monitor.scale * 100) + " %");
                            else
                                parts.push("off");
                            return parts.join(" · ");
                        }
                    }
                }
                Toggle {
                    checked: card.on
                    // the last enabled screen stays on; the laptop panel can
                    // only be off while an external monitor is on
                    enabled: !(card.on && Displays.enabledCount <= 1)
                    onToggled: value => Displays.setEnabled(card.monitor, value)
                }
            }

            GridLayout {
                visible: card.on && !card.mirroring
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 12
                rowSpacing: 8

                Label {
                    text: "Resolution"
                    color: Theme.fgMuted
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    Layout.topMargin: 7
                }
                Dropdown {
                    Layout.fillWidth: true
                    options: card.resolutions
                    value: card.monitor.width + "x" + card.monitor.height
                    onPicked: value => {
                        // best refresh rate at the new resolution
                        const m = card.modes.find(x => x.width + "x" + x.height === value);
                        if (m)
                            Displays.setMonitor(card.monitor, { mode: m.mode });
                    }
                }

                Label {
                    text: "Refresh rate"
                    color: Theme.fgMuted
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    Layout.topMargin: 7
                }
                Dropdown {
                    Layout.fillWidth: true
                    options: card.rates
                    value: card.currentMode?.mode ?? ""
                    onPicked: value => Displays.setMonitor(card.monitor, { mode: value })
                }

                Label {
                    text: "Scale"
                    color: Theme.fgMuted
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    Layout.topMargin: 7
                }
                Dropdown {
                    Layout.fillWidth: true
                    options: card.scales
                    value: card.currentScale
                    onPicked: value => Displays.setMonitor(card.monitor, { scale: value })
                }

                Label {
                    text: "Rotation"
                    color: Theme.fgMuted
                }
                Segmented {
                    Layout.fillWidth: true
                    value: String(card.monitor.transform ?? 0)
                    options: [
                        { value: "0", label: "Normal" },
                        { value: "1", label: "90°" },
                        { value: "2", label: "180°" },
                        { value: "3", label: "270°" }
                    ]
                    onPicked: value => Displays.setMonitor(card.monitor, { transform: Number(value) })
                }

                Label {
                    text: "Adaptive sync"
                    color: Theme.fgMuted
                }
                Segmented {
                    Layout.fillWidth: true
                    value: String(card.mp.vrr ?? 0)
                    options: [
                        { value: "0", label: "Off" },
                        { value: "2", label: "Fullscreen" },
                        { value: "1", label: "Always" }
                    ]
                    onPicked: value => Displays.setMonitor(card.monitor, { vrr: Number(value) })
                }
            }
        }
    }
}
