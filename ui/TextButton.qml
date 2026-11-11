import QtQuick
import qs.config

Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    signal clicked

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 30
    radius: 8
    color: primary ? Theme.primary : area.containsMouse ? Qt.lighter(Theme.elevated, 1.2) : Theme.elevated
    opacity: enabled ? 1 : 0.4

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.bg : Theme.fg
        font.bold: root.primary
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
