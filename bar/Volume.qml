import QtQuick
import Quickshell
import qs.config
import qs.services

// Click: sound popup. Scroll: volume. Right-click: mute.
BarButton {
    readonly property real v: Audio.volume

    function step(delta: real): void {
        if (Audio.sink?.audio)
            Audio.sink.audio.volume = Math.max(0, Math.min(1, v + delta));
    }

    visible: Audio.sink !== null
    // nf-md-volume_off / low / medium / high
    text: (Audio.muted ? "\u{f0581}" : v < 0.34 ? "\u{f057f}" : v < 0.67 ? "\u{f0580}" : "\u{f057e}") + "  " + Math.round(v * 100) + "%"
    textColor: Audio.muted ? Theme.fgMuted : Theme.fg
    onScrolled: up => step(up ? 0.05 : -0.05)
    highlighted: Popups.current === "audio"
    onClicked: Popups.toggle("audio")
    onRightClicked: if (Audio.sink?.audio) Audio.sink.audio.muted = !Audio.muted
}
