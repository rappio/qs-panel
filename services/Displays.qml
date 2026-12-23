pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Monitors and their layout, for the Displays popup.
//
// Hyprland does the work: display_policy.lua (hypr/ in this repo, installed
// in ~/.config/hypr) lays out the internal screen and the external monitors
// from ~/.config/hypr/display_prefs.lua, which this service writes. A change is first applied live with
// `display_preview(...)` and only written to disk when it is kept; it reverts
// on its own after `confirmSeconds` (a mode the monitor cannot show must not
// leave you without a picture).
//
// prefs: { laptop: "off" | "left" | "right" | "mirror",
//          monitors: { "<description>": { mode, scale, transform, vrr, disabled } } }
// The same prefs are kept as JSON in the panel's state directory, so the popup
// can read them back.
Singleton {
    id: root

    // The internal (laptop) screen: the first eDP/LVDS/DSI output by name, the
    // same rule display_policy.lua uses. "" on a desktop.
    readonly property string internalName: monitors.map(m => m.name).filter(n => /^(eDP|LVDS|DSI)/.test(n)).sort()[0] ?? ""
    readonly property int confirmSeconds: 15

    // From `hyprctl monitors all -j`, without Hyprland's virtual outputs.
    property var monitors: []
    readonly property var internal: monitors.find(m => m.name === internalName) ?? null
    readonly property var externals: monitors.filter(m => m.name !== internalName)
    readonly property int enabledCount: monitors.filter(m => !m.disabled).length

    property var prefs: ({ laptop: "off", monitors: {} })

    // Pending change: live but not saved yet.
    property bool pending: false
    property int countdown: 0
    property var _saved: null // prefs to go back to

    // "laptop" | "external" | "extend" | "mirror": the layout buttons
    readonly property string layout: {
        const active = externals.filter(m => !(prefs.monitors[m.description]?.disabled));
        if (externals.length > 0 && active.length === 0)
            return "laptop";
        if (prefs.laptop === "left" || prefs.laptop === "right")
            return "extend";
        if (prefs.laptop === "mirror")
            return "mirror";
        return "external";
    }

    function refresh(): void {
        listProc.running = true;
    }

    function monitorPrefs(m: var): var {
        return prefs.monitors[m.description] ?? {};
    }

    // Modes as [{ width, height, rate, mode: "WxH@R" }], best first, without duplicates.
    function modes(m: var): var {
        const seen = {};
        const out = [];
        for (const s of m.availableModes ?? []) {
            const r = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(s);
            if (!r)
                continue;
            const mode = r[1] + "x" + r[2] + "@" + r[3];
            if (seen[mode])
                continue;
            seen[mode] = true;
            out.push({ width: +r[1], height: +r[2], rate: +r[3], mode: mode });
        }
        out.sort((a, b) => b.width * b.height - a.width * a.height || b.rate - a.rate);
        return out;
    }

    // --- changes (each one is previewed, then kept or reverted) ---

    function setLayout(layout: string): void {
        const p = _copy(prefs);
        for (const m of externals) {
            const mp = p.monitors[m.description] ?? {};
            mp.disabled = layout === "laptop";
            p.monitors[m.description] = mp;
        }
        if (layout === "external")
            p.laptop = "off";
        else if (layout === "mirror")
            p.laptop = "mirror";
        else if (layout === "extend")
            p.laptop = prefs.laptop === "right" ? "right" : "left";
        _change(p);
    }

    function setLaptopSide(side: string): void {
        const p = _copy(prefs);
        p.laptop = side;
        _change(p);
    }

    // Turning a monitor on or off. The laptop panel maps to the layout (it is
    // only off while an external monitor is on); external monitors get
    // `disabled`. The last enabled monitor cannot be turned off.
    function setEnabled(m: var, on: bool): void {
        if (!on && enabledCount <= 1 && !m.disabled)
            return;
        const p = _copy(prefs);
        if (m.name === internalName) {
            p.laptop = on ? (prefs.laptop === "right" ? "right" : "left") : "off";
        } else {
            const mp = p.monitors[m.description] ?? {};
            mp.disabled = !on;
            p.monitors[m.description] = mp;
        }
        _change(p);
    }

    // values: any of { mode, scale, transform, vrr }
    function setMonitor(m: var, values: var): void {
        const p = _copy(prefs);
        const mp = p.monitors[m.description] ?? {};
        for (const k in values)
            mp[k] = values[k];
        p.monitors[m.description] = mp;
        _change(p);
    }

    function keep(): void {
        if (!pending)
            return;
        pending = false;
        countdown = 0;
        _save(prefs);
    }

    function revert(): void {
        if (!pending)
            return;
        pending = false;
        countdown = 0;
        prefs = _saved;
        _eval("display_reload()");
    }

    // --- internals ---

    function _change(p: var): void {
        if (!pending)
            _saved = _copy(prefs);
        prefs = p;
        pending = true;
        countdown = confirmSeconds;
        _eval("display_preview(" + _lua(p) + ")");
    }

    function _save(p: var): void {
        jsonFile.setText(JSON.stringify(p, null, 2) + "\n");
        luaFile.setText("-- Generated by the Quickshell panel (Displays popup); edits are overwritten.\n"
            + "-- Read by display_policy.lua. Layout and per-monitor settings, monitors keyed by description.\n"
            + "return " + _lua(p) + "\n");
    }

    function _copy(v: var): var {
        return JSON.parse(JSON.stringify(v));
    }

    // JS value -> Lua literal
    function _lua(v: var): string {
        if (v === null || v === undefined)
            return "nil";
        if (typeof v === "boolean" || typeof v === "number")
            return String(v);
        if (typeof v === "string")
            return "\"" + v.replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\n/g, "\\n") + "\"";
        const parts = [];
        for (const k in v) {
            if (v[k] === null || v[k] === undefined)
                continue;
            parts.push("[" + _lua(k) + "] = " + _lua(v[k]));
        }
        return "{ " + parts.join(", ") + " }";
    }

    property var _queue: []
    function _eval(code: string): void {
        _queue = _queue.concat([code]);
        _next();
    }
    function _next(): void {
        if (evalProc.running || _queue.length === 0)
            return;
        evalProc.command = ["hyprctl", "eval", _queue[0]];
        _queue = _queue.slice(1);
        evalProc.running = true;
    }

    Process {
        id: evalProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "ok")
                    console.warn("Displays: hyprctl eval:", text.trim());
            }
        }
        onExited: {
            settle.restart();
            root._next();
        }
    }

    // The policy applies 500 ms after a monitor event; read the result after that.
    Timer {
        id: settle
        interval: 800
        onTriggered: root.refresh()
    }

    Timer {
        running: root.pending
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown -= 1;
            if (root.countdown <= 0)
                root.revert();
        }
    }

    Process {
        id: listProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text).filter(m => m.name !== "FALLBACK" && !m.name.startsWith("HEADLESS"));
                } catch (e) {
                    console.warn("Displays: cannot parse hyprctl monitors:", e);
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["monitoradded", "monitorremoved", "monitoraddedv2", "monitorremovedv2", "configreloaded"].includes(event.name))
                settle.restart();
        }
    }

    FileView {
        id: jsonFile
        path: Quickshell.statePath("displays.json")
        printErrors: false
        onLoaded: {
            try {
                const p = JSON.parse(text());
                p.laptop = p.laptop ?? "off";
                p.monitors = p.monitors ?? {};
                if (!root.pending)
                    root.prefs = p;
            } catch (e) {}
        }
    }

    FileView {
        id: luaFile
        path: Quickshell.env("HOME") + "/.config/hypr/display_prefs.lua"
        printErrors: false
        blockLoading: false
    }

    Component.onCompleted: refresh()
}
