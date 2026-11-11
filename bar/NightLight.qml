import QtQuick
import qs.config
import qs.services

// Click: settings popup. Right-click: quick on/off.
BarButton {
    highlighted: Popups.current === "nightlight"
    // nf-md-weather_night (active) / weather_sunset (scheduled, waiting) / weather_sunny (off)
    text: Sunset.active ? "\u{f0594}" : Sunset.enabled ? "\u{f059a}" : "\u{f0599}"
    textColor: Sunset.active ? Theme.yellow : Sunset.enabled ? Theme.fg : Theme.fgMuted
    onClicked: Popups.toggle("nightlight")
    onRightClicked: Sunset.toggle()
}
