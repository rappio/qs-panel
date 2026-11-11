import QtQuick
import QtQuick.Layouts
import qs.config
import qs.ui

// Month view, weeks starting on Monday, with ISO week numbers.
ColumnLayout {
    id: root

    required property date today
    // First day of the month being shown.
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)

    readonly property var cells: {
        const first = new Date(month.getFullYear(), month.getMonth(), 1);
        const lead = (first.getDay() + 6) % 7; // Monday = 0
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(first.getFullYear(), first.getMonth(), 1 - lead + i));
        return out;
    }

    function shift(months: int): void {
        month = new Date(month.getFullYear(), month.getMonth() + months, 1);
    }

    function isoWeek(d: var): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }

    function sameDay(a: var, b: var): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    spacing: 6

    RowLayout {
        IconButton {
            icon: "\u{f0141}" // chevron-left
            onClicked: root.shift(-1)
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(root.month, "MMMM yyyy")
            font.bold: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.month = new Date(root.today.getFullYear(), root.today.getMonth(), 1)
            }
        }
        IconButton {
            icon: "\u{f0142}" // chevron-right
            onClicked: root.shift(1)
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 8
        rowSpacing: 2
        columnSpacing: 2

        Label {
            Layout.preferredWidth: 28
            text: "Wk"
            color: Theme.fgMuted
            font.pixelSize: Theme.fontSize - 2
            horizontalAlignment: Text.AlignHCenter
        }
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

            Label {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? Theme.red : Theme.fgMuted
                font.pixelSize: Theme.fontSize - 2
            }
        }

        Repeater {
            // 6 rows × (week number + 7 days)
            model: 48

            Rectangle {
                id: cell

                required property int index
                readonly property int row: Math.floor(index / 8)
                readonly property int col: index % 8
                readonly property bool isWeek: col === 0
                readonly property date day: root.cells[row * 7 + Math.max(0, col - 1)]
                readonly property bool inMonth: day.getMonth() === root.month.getMonth()
                readonly property bool isToday: !isWeek && root.sameDay(day, root.today)

                Layout.fillWidth: !isWeek
                Layout.preferredWidth: 28
                implicitHeight: 28
                radius: 8
                color: isToday ? Theme.primary : "transparent"

                Label {
                    anchors.centerIn: parent
                    text: cell.isWeek ? root.isoWeek(cell.day) : cell.day.getDate()
                    font.pixelSize: cell.isWeek ? Theme.fontSize - 2 : Theme.fontSize
                    font.bold: cell.isToday
                    color: cell.isToday ? Theme.bg : cell.isWeek || !cell.inMonth ? Qt.alpha(Theme.fgMuted, cell.isWeek ? 1 : 0.5) : cell.col >= 6 ? Theme.red : Theme.fg
                }
            }
        }
    }
}
