import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.services

// Click: devices popup. Right-click: adapter on/off.
BarButton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int connected: adapter ? adapter.devices.values.filter(d => d.connected).length : 0

    visible: adapter !== null
    // nf-md-bluetooth_off / bluetooth_connect / bluetooth
    text: !adapter?.enabled ? "\u{f00b2}" : connected > 0 ? "\u{f00b1}" : "\u{f00af}"
    textColor: !adapter?.enabled ? Theme.fgMuted : connected > 0 ? Theme.primary : Theme.fg
    highlighted: Popups.current === "bluetooth"
    onClicked: Popups.toggle("bluetooth")
    onRightClicked: adapter.enabled = !adapter.enabled
}
