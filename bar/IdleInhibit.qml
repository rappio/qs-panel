import QtQuick
import qs.config
import qs.services

// Keeps the screen awake while active.
BarButton {
    text: Idle.inhibited ? "\u{f0176}" : "\u{f06ca}" // nf-md-coffee / coffee_outline
    textColor: Idle.inhibited ? Theme.primary : Theme.fgMuted
    onClicked: Idle.inhibited = !Idle.inhibited
}
