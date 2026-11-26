import QtQuick
import Quickshell
import qs.config
import qs.services

// Click: slider popup. Scroll: step through the same DDC-aware script the keys use.
BarButton {
    function step(up: bool): void {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/brightness-smart.sh", up ? "i" : "d"]);
    }

    visible: Brightness.device !== ""
    icon: "\u{f00de}" // nf-md-brightness_5
    text: Math.round(Brightness.fraction * 100) + "%"
    accent: Theme.yellow
    highlighted: Popups.current === "brightness"
    onClicked: Popups.toggle("brightness")
    onScrolled: up => step(up)
}
