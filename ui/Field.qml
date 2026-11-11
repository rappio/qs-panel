import QtQuick
import qs.config

// Single-line text input.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    signal accepted

    function focusInput(): void {
        input.forceActiveFocus();
    }

    implicitWidth: 200
    implicitHeight: 32
    radius: 8
    color: Theme.surface
    border.width: 1
    border.color: input.activeFocus ? Theme.primary : Theme.elevated

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.fg
        selectionColor: Theme.primary
        selectedTextColor: Theme.bg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        onAccepted: root.accepted()
    }

    Label {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === ""
        text: root.placeholder
        color: Theme.fgMuted
    }
}
