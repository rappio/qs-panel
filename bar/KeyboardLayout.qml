import QtQuick
import qs.config
import qs.services

// Current layout; click switches to the next one.
BarButton {
    icon: "\u{f097b}" // nf-md-keyboard_outline
    text: Keyboard.code
    accent: Theme.yellow
    onClicked: Keyboard.next()
}
