import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.ui

// Calendar plus world clock. The slider scrubs through today in local time
// and every zone shows what its clock reads at that moment, so you can find a
// time that works in several places.
PopupPanel {
    name: "clock"
    panelWidth: 440

    content: ColumnLayout {
        id: root

        // Minutes into today (local) picked with the slider; -1 = follow the clock.
        property int scrub: -1
        readonly property bool live: scrub < 0
        readonly property date now: clock.date
        readonly property double instant: live ? now.getTime() : new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, scrub).getTime()
        readonly property int localOffset: WorldClock.offsets["local"] ?? -now.getTimezoneOffset()
        property string search: ""
        readonly property var matches: {
            const q = search.trim().toLowerCase().replace(/ /g, "_");
            if (q.length < 2)
                return [];
            return WorldClock.allZones.filter(z => z.toLowerCase().includes(q) && !WorldClock.zones.includes(z)).slice(0, 5);
        }

        onInstantChanged: WorldClock.instant = instant
        Component.onCompleted: {
            WorldClock.instant = instant;
            WorldClock.loadAllZones();
        }

        // Wall-clock fields of `instant` in a zone with the given UTC offset.
        function wall(offsetMinutes: int): var {
            const d = new Date(instant + offsetMinutes * 60000);
            return { h: d.getUTCHours(), m: d.getUTCMinutes(), day: Math.floor(d.getTime() / 86400000), weekday: d.getUTCDay() };
        }

        function hhmm(w: var): string {
            return String(w.h).padStart(2, "0") + ":" + String(w.m).padStart(2, "0");
        }

        // Green during office hours, dimmed at night.
        function tone(w: var): color {
            const t = w.h + w.m / 60;
            return t >= 9 && t < 18 ? Theme.green : t >= 7 && t < 23 ? Theme.fg : Theme.fgMuted;
        }

        spacing: 12

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        Calendar {
            Layout.fillWidth: true
            today: root.now
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.elevated
        }

        // ── Time scrubber ───────────────────────────────────────────────
        RowLayout {
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: root.live ? "World time · now" : "World time · when it is " + root.hhmm(root.wall(root.localOffset)) + " here"
                font.bold: true
                color: root.live ? Theme.fg : Theme.yellow
            }
            TextButton {
                visible: !root.live
                text: "Now"
                onClicked: root.scrub = -1
            }
        }
        Slider {
            Layout.fillWidth: true
            from: 0
            to: 1425
            step: 15
            fill: root.live ? Theme.primary : Theme.yellow
            value: root.live ? root.now.getHours() * 60 + root.now.getMinutes() : root.scrub
            onMoved: value => root.scrub = Math.round(value)
        }
        RowLayout {
            Layout.topMargin: -8
            Repeater {
                model: ["00", "06", "12", "18", "24"]
                Label {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: index === 0 ? Text.AlignLeft : index === 4 ? Text.AlignRight : Text.AlignHCenter
                    text: modelData
                    color: Theme.fgMuted
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }

        // ── Zones ───────────────────────────────────────────────────────
        Repeater {
            model: ["local", ...WorldClock.zones]

            Rectangle {
                id: zoneRow

                required property string modelData
                readonly property bool isLocal: modelData === "local"
                readonly property bool known: WorldClock.offsets[modelData] !== undefined
                readonly property int offset: WorldClock.offsets[modelData] ?? 0
                readonly property var w: root.wall(offset)
                readonly property var here: root.wall(root.localOffset)
                readonly property int dayDiff: w.day - here.day
                readonly property real hoursDiff: (offset - root.localOffset) / 60

                Layout.fillWidth: true
                implicitHeight: 46
                radius: 10
                color: Theme.surface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Label {
                            Layout.fillWidth: true
                            text: zoneRow.isLocal ? WorldClock.city(WorldClock.localZone) + " (here)" : WorldClock.city(zoneRow.modelData)
                            font.bold: zoneRow.isLocal
                        }
                        Label {
                            Layout.fillWidth: true
                            color: Theme.fgMuted
                            font.pixelSize: Theme.fontSize - 2
                            text: {
                                if (!zoneRow.known)
                                    return "Unknown timezone";
                                const utc = "UTC" + (zoneRow.offset >= 0 ? "+" : "−") + String(Math.abs(zoneRow.offset) / 60).replace(/\.5$/, ":30").replace(/\.75$/, ":45");
                                if (zoneRow.isLocal)
                                    return utc;
                                const d = zoneRow.hoursDiff;
                                const rel = d === 0 ? "same time" : (d > 0 ? "+" : "−") + Math.abs(d) + " h";
                                const day = zoneRow.dayDiff > 0 ? " · tomorrow" : zoneRow.dayDiff < 0 ? " · yesterday" : "";
                                return utc + " · " + rel + day;
                            }
                        }
                    }
                    Label {
                        text: zoneRow.known ? root.hhmm(zoneRow.w) : "--:--"
                        font.pixelSize: 20
                        font.bold: true
                        color: zoneRow.known ? root.tone(zoneRow.w) : Theme.fgMuted
                    }
                    IconButton {
                        opacity: zoneRow.isLocal ? 0 : 1
                        enabled: !zoneRow.isLocal
                        implicitWidth: 24
                        implicitHeight: 24
                        icon: "\u{f0156}" // close
                        tint: Theme.fgMuted
                        onClicked: WorldClock.remove(zoneRow.modelData)
                    }
                }
            }
        }

        // ── Add a zone ──────────────────────────────────────────────────
        Field {
            id: searchField
            Layout.fillWidth: true
            placeholder: "Add a city or timezone, e.g. Tokyo"
            onTextChanged: root.search = text
            onAccepted: {
                if (root.matches.length > 0) {
                    const zone = root.matches[0];
                    text = "";
                    WorldClock.add(zone);
                }
            }
        }
        Repeater {
            model: root.matches

            Rectangle {
                id: match

                required property string modelData

                Layout.fillWidth: true
                implicitHeight: 30
                radius: 8
                color: matchArea.containsMouse ? Theme.elevated : "transparent"

                Label {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    verticalAlignment: Text.AlignVCenter
                    text: match.modelData.replace(/_/g, " ")
                }
                MouseArea {
                    id: matchArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        // Adding the zone rebuilds this list and destroys this
                        // row, so clear the field before, not after.
                        const zone = match.modelData;
                        searchField.text = "";
                        WorldClock.add(zone);
                    }
                }
            }
        }
    }
}
