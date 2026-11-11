import QtQuick
import qs.config
import qs.services

// Click: notification center. Right-click: Do Not Disturb.
BarButton {
    readonly property int count: Notifs.list.length

    highlighted: Notifs.centerOpen
    // nf-md-bell_off / bell_badge / bell_outline
    text: (Notifs.dnd ? "\u{f009b}" : count > 0 ? "\u{f116b}" : "\u{f009c}") + (count > 0 ? "  " + count : "")
    textColor: Notifs.dnd ? Theme.fgMuted : count > 0 ? Theme.fg : Theme.fgMuted
    onClicked: Notifs.toggleCenter()
    onRightClicked: Notifs.toggleDnd()
}
