import QtQuick
import Quickshell
import qs.services

// Click: slider popup. Scroll: step through the same DDC-aware script the keys use.
BarButton {
    function step(up: bool): void {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/brightness-smart.sh", up ? "i" : "d"]);
    }

    visible: Brightness.device !== ""
    text: "\u{f00df}  " + Math.round(Brightness.fraction * 100) + "%" // nf-md-brightness_6
    highlighted: Popups.current === "brightness"
    onClicked: Popups.toggle("brightness")
    onScrolled: up => step(up)
}
