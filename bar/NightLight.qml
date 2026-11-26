import QtQuick
import qs.config
import qs.services

// Click: settings popup. Right-click: quick on/off.
BarButton {
    highlighted: Popups.current === "nightlight"
    // nf-md-weather_night (active) / weather_sunset (scheduled, waiting) / weather_sunny (off)
    icon: Sunset.active ? "\u{f0594}" : Sunset.enabled ? "\u{f059a}" : "\u{f0599}"
    text: Sunset.active ? "On" : ""
    accent: Sunset.active || Sunset.enabled ? Theme.yellow : Theme.fgMuted
    onClicked: Popups.toggle("nightlight")
    onRightClicked: Sunset.toggle()
}
