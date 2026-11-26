import QtQuick
import qs.config
import qs.services

// Click: notification center. Right-click: Do Not Disturb.
BarButton {
    readonly property int count: Notifs.list.length

    highlighted: Notifs.centerOpen
    // nf-md-bell_off / bell_badge / bell_outline
    icon: Notifs.dnd ? "\u{f009b}" : count > 0 ? "\u{f116b}" : "\u{f009c}"
    text: count > 0 ? String(count).padStart(2, "0") : ""
    accent: Notifs.dnd ? Theme.fgMuted : Theme.green
    onClicked: Notifs.toggleCenter()
    onRightClicked: Notifs.toggleDnd()
}
