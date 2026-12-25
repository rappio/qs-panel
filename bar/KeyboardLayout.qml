import QtQuick
import qs.config
import qs.services

// Current layout; click switches to the next one. Turns red with a Caps Lock
// icon while Caps Lock is on.
BarButton {
    // nf-md-apple_keyboard_caps / keyboard_outline
    icon: Keyboard.capsLock ? "\u{f0632}" : "\u{f097b}"
    text: Keyboard.code
    accent: Keyboard.capsLock ? Theme.red : Theme.yellow
    onClicked: Keyboard.next()
}
