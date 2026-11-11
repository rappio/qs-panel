pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Active keyboard layout of Hyprland's main keyboard.
//
// `manualSwitch()` fires only for switches the user made. Layout changes that
// hyprland-per-window-layout applies on window focus are recognised by timing:
// they arrive right after an `activewindowv2` event, so any layout change
// within `focusGraceMs` of a focus change is treated as automatic.
Singleton {
    id: root

    // Short codes for every configured layout, e.g. ["EN", "RU", "UA"].
    property list<string> layouts: []
    property int index: -1
    readonly property string code: index >= 0 && index < layouts.length ? layouts[index] : "??"

    signal manualSwitch

    readonly property int focusGraceMs: 300

    property double _lastFocus: 0
    property bool _manualPending: false
    property bool _forceShow: false
    property bool _dirty: false
    property bool _loaded: false

    function next(): void {
        _forceShow = true;
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "current", "next"]);
    }

    function _code(xkb: string): string {
        const c = xkb.trim().toLowerCase();
        return c === "us" ? "EN" : c.slice(0, 2).toUpperCase();
    }

    function _refresh(): void {
        if (query.running)
            _dirty = true;
        else
            query.running = true;
    }

    function _apply(json: string): void {
        let kb;
        try {
            const keyboards = JSON.parse(json).keyboards;
            kb = keyboards.find(k => k.main) ?? keyboards[0];
        } catch (e) {
            console.warn("Keyboard: cannot parse hyprctl devices:", e);
            return;
        }
        if (!kb)
            return;

        const changed = kb.active_layout_index !== index;
        layouts = kb.layout.split(",").map(_code);
        index = kb.active_layout_index;

        if (_loaded && changed && (_manualPending || _forceShow))
            manualSwitch();
        _loaded = true;
        _manualPending = false;
        _forceShow = false;
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activewindowv2") {
                root._lastFocus = Date.now();
            } else if (event.name === "activelayout") {
                if (Date.now() - root._lastFocus > root.focusGraceMs)
                    root._manualPending = true;
                debounce.restart();
            }
        }
    }

    // One switch emits an event per keyboard device; collapse them.
    Timer {
        id: debounce
        interval: 30
        onTriggered: root._refresh()
    }

    Process {
        id: query
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root._apply(text);
                if (root._dirty) {
                    root._dirty = false;
                    query.running = true;
                }
            }
        }
    }
}
