import QtQuick
import qs.config
import qs.services

// Keeps the screen awake while active.
BarButton {
    icon: Idle.inhibited ? "\u{f0176}" : "\u{f06ca}" // nf-md-coffee / coffee_outline
    text: Idle.inhibited ? "On" : ""
    accent: Idle.inhibited ? Theme.green : Theme.fgMuted
    onClicked: Idle.inhibited = !Idle.inhibited
}
