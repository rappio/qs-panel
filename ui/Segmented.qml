import QtQuick
import QtQuick.Layouts
import qs.config

// Row of mutually exclusive choices. options: [{ value, label }]
Rectangle {
    id: root

    property var options: []
    property string value: ""
    signal picked(string value)

    implicitHeight: 34
    radius: 10
    color: Theme.surface

    RowLayout {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 3

        Repeater {
            model: root.options

            Rectangle {
                id: cell

                required property var modelData
                readonly property bool current: root.value === modelData.value

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: current ? Theme.elevated : "transparent"

                Label {
                    anchors.centerIn: parent
                    text: cell.modelData.label
                    color: cell.current ? Theme.fg : Theme.fgMuted
                    font.bold: cell.current
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(cell.modelData.value)
                }
            }
        }
    }
}
