pragma Singleton

import QtQuick
import Quickshell

// Palette carried over from ~/.config/wayle/runtime.toml (Tokyo Night Moon).
Singleton {
    readonly property color bg: "#1e2030"
    readonly property color surface: "#222436"
    readonly property color elevated: "#2f334d"
    readonly property color fg: "#c8d3f5"
    readonly property color fgMuted: "#828bb8"
    readonly property color primary: "#82aaff"
    readonly property color red: "#ff757f"
    readonly property color yellow: "#ffc777"
    readonly property color green: "#c3e88d"
    readonly property color blue: "#86e1fc"

    readonly property string fontFamily: "CaskaydiaCove Nerd Font Propo"
    readonly property int fontSize: 13

    readonly property int barHeight: 33
    readonly property int barMargin: 4
    readonly property int pillPadding: 10
    readonly property int spacing: 6

    // QSP_BAR_EDGE=top puts the bar on the top edge, so it can run next to
    // wayle (which owns the bottom edge) during development.
    readonly property bool barOnTop: Quickshell.env("QSP_BAR_EDGE") === "top"
}
