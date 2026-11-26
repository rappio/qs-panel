import QtQuick
import qs.config
import qs.services

// Shown while an app records from a microphone. Click: sound popup.
// Right-click: mute the microphone.
BarButton {
    visible: Audio.recording.length > 0
    text: Audio.micMuted ? "\u{f036d}" : "\u{f036c}" // nf-md-microphone_off / microphone
    textColor: Audio.micMuted ? Theme.fgMuted : Theme.red
    onClicked: Popups.toggle("audio")
    onRightClicked: if (Audio.source?.audio) Audio.source.audio.muted = !Audio.micMuted
}
