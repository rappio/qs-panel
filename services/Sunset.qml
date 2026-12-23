pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Night light. Runs hyprsunset while `active`; temperature and gamma changes
// are pushed to the running instance over its IPC, so sliders preview live.
//
// Modes (Settings.data.sunsetMode):
//   "off"      never
//   "on"       always
//   "schedule" between sunsetFrom and sunsetTo (may cross midnight)
//   "sun"      from sunset to sunrise at Settings.data.latitude/longitude
Singleton {
    id: root

    readonly property var cfg: Settings.data
    readonly property string mode: cfg.sunsetMode
    readonly property bool enabled: mode !== "off"

    readonly property int nowMinutes: clock.date.getHours() * 60 + clock.date.getMinutes()
    // [sunrise, sunset] as local minutes of the day; null during polar day/night.
    readonly property var sun: sunTimes(clock.date, cfg.latitude, cfg.longitude)
    readonly property int fromMinutes: mode === "sun" ? (sun ? sun[1] : 0) : parse(cfg.sunsetFrom)
    readonly property int toMinutes: mode === "sun" ? (sun ? sun[0] : 0) : parse(cfg.sunsetTo)
    readonly property bool active: mode === "on" || ((mode === "schedule" || mode === "sun") && inRange(nowMinutes, fromMinutes, toMinutes))

    // Quick toggle: off ↔ the last non-off mode.
    function toggle(): void {
        setMode(enabled ? "off" : cfg.sunsetLastMode);
    }

    function setMode(m: string): void {
        if (m !== "off")
            cfg.sunsetLastMode = m;
        cfg.sunsetMode = m;
    }

    function parse(hhmm: string): int {
        const m = /^(\d{1,2}):(\d{2})$/.exec(hhmm.trim());
        return m ? (Math.min(23, parseInt(m[1])) * 60 + Math.min(59, parseInt(m[2]))) : 0;
    }

    function format(minutes: int): string {
        const m = ((Math.round(minutes) % 1440) + 1440) % 1440;
        return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
    }

    function inRange(now: int, from: int, to: int): bool {
        if (from === to)
            return false;
        return from < to ? now >= from && now < to : now >= from || now < to;
    }

    // NOAA sunrise/sunset approximation (accurate to a minute or two).
    function sunTimes(date: var, lat: real, lon: real): var {
        const start = new Date(date.getFullYear(), 0, 0);
        const day = Math.floor((date - start) / 86400000);
        const g = 2 * Math.PI / 365 * (day - 1);
        const eqtime = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
        const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
        const rad = Math.PI / 180;
        const cosH = Math.cos(90.833 * rad) / (Math.cos(lat * rad) * Math.cos(decl)) - Math.tan(lat * rad) * Math.tan(decl);
        if (cosH < -1 || cosH > 1)
            return null;
        const ha = Math.acos(cosH) / rad;
        const offset = -date.getTimezoneOffset();
        const wrap = m => ((Math.round(m) % 1440) + 1440) % 1440;
        return [wrap(720 - 4 * (lon + ha) - eqtime + offset), wrap(720 - 4 * (lon - ha) - eqtime + offset)];
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // hyprsunset exits at once when another CTM manager runs (only one can), e.g.
    // a hyprsunset the desktop autostarts. Log why and retry a few times; the
    // count resets whenever night light turns off and on again.
    property bool _up: true
    property int _retries: 0
    property string _lastLine: ""
    onActiveChanged: {
        _retries = 0;
        _up = true;
    }

    Process {
        id: daemon
        // Bound once at start; later changes go through `push`.
        command: ["hyprsunset", "-t", root.cfg.sunsetTemperature, "-g", root.cfg.sunsetGamma]
        running: root.active && root._up
        stdout: SplitParser {
            onRead: data => root._lastLine = data
        }
        onExited: code => {
            if (!root.active)
                return;
            console.warn("Sunset: hyprsunset exited (" + code + "): " + root._lastLine);
            root._up = false;
            if (root._retries < 3) {
                root._retries += 1;
                retry.restart();
            }
        }
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: root._up = true
    }

    Connections {
        target: root.cfg
        function onSunsetTemperatureChanged() {
            push.restart();
        }
        function onSunsetGammaChanged() {
            push.restart();
        }
    }

    Timer {
        id: push
        interval: 80
        onTriggered: {
            if (!daemon.running)
                return;
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root.cfg.sunsetTemperature)]);
            Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(root.cfg.sunsetGamma)]);
        }
    }
}
