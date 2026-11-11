import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services

Pill {
    WrapperMouseArea {
        cursorShape: Qt.PointingHandCursor
        onClicked: Keyboard.next()

        BarText {
            text: "\u{f030c}  " + Keyboard.code // nf-md-keyboard
        }
    }
}
