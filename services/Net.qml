pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Network state and actions.
//
// Wi-Fi scanning/connecting and radio state come from Quickshell.Networking.
// Everything that module does not cover (per-device IP details, all saved
// profiles, VPN/WireGuard, IP/DNS editing) goes through `nmcli`, refreshed
// whenever `nmcli monitor` reports a change.
Singleton {
    id: root

    // ── Quickshell.Networking ────────────────────────────────────────────
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifiNetworks: wifi ? wifi.networks.values : []
    readonly property var activeWifi: wifiNetworks.find(n => n.connected) ?? null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property int connectivity: Networking.connectivity
    readonly property bool portal: connectivity === NetworkConnectivity.Portal

    // ── nmcli ────────────────────────────────────────────────────────────
    // [{ device, type, state, connection, mac, ip4: [], gateway, dns: [], ip6: [] }]
    property var devices: []
    // [{ name, uuid, type, autoconnect, active, device }]
    property var profiles: []
    readonly property var vpns: profiles.filter(p => p.type === "vpn" || p.type === "wireguard")
    readonly property var saved: profiles.filter(p => p.type === "802-11-wireless" || p.type === "802-3-ethernet")
    readonly property bool vpnActive: vpns.some(p => p.active)
    // The profile the machine is online through (Wi-Fi preferred: that is where portals live).
    readonly property var activeProfile: saved.find(p => p.active && p.type === "802-11-wireless") ?? saved.find(p => p.active) ?? null
    property bool activePortalMode: false
    onActiveProfileChanged: _loadPortalMode()
    onProfilesChanged: _loadPortalMode()

    function _loadPortalMode(): void {
        if (!activeProfile)
            activePortalMode = false;
        else
            loadIp(activeProfile.uuid, ip => root.activePortalMode = ip.portalMode);
    }
    property bool airplane: false

    property string lastError: ""
    property bool busy: false

    // ── Panel visibility ─────────────────────────────────────────────────
    property bool panelOpen: false
    property int panelTab: 0 // 0 Wi-Fi, 1 Devices, 2 Saved, 3 VPN
    property double _closedAt: 0

    function togglePanel(): void {
        // The click that dismisses the panel's focus grab also reaches the
        // bar button; don't let it reopen the panel immediately.
        if (!panelOpen && Date.now() - _closedAt < 200)
            return;
        panelOpen = !panelOpen;
    }

    onPanelOpenChanged: {
        if (!panelOpen)
            _closedAt = Date.now();
        else
            refresh();
        if (wifi)
            wifi.scannerEnabled = panelOpen;
    }

    // ── Actions ──────────────────────────────────────────────────────────
    function setWifiEnabled(on: bool): void {
        Networking.wifiEnabled = on;
    }

    function setAirplane(on: bool): void {
        nm(["radio", "all", on ? "off" : "on"]);
    }

    function connectHidden(ssid: string, psk: string): void {
        const args = ["device", "wifi", "connect", ssid, "hidden", "yes"];
        if (psk !== "")
            args.push("password", psk);
        nm(args);
    }

    function setDeviceUp(device: string, up: bool): void {
        nm(["device", up ? "connect" : "disconnect", device]);
    }

    // True if NetworkManager has a profile with this name. Quickshell's own
    // `known` flag misses some saved networks (e.g. a WPA2 profile for an AP
    // that now also advertises WPA3), so the Wi-Fi list checks both.
    function hasProfile(name: string): bool {
        return profiles.some(p => p.type === "802-11-wireless" && p.name === name);
    }

    function connectProfile(name: string): void {
        nm(["connection", "up", "id", name]);
    }

    function setProfileActive(uuid: string, up: bool): void {
        nm(["connection", up ? "up" : "down", "uuid", uuid]);
    }

    function setAutoconnect(uuid: string, on: bool): void {
        nm(["connection", "modify", "uuid", uuid, "connection.autoconnect", on ? "yes" : "no"]);
    }

    function forgetByName(name: string): void {
        nm(["connection", "delete", "id", name]);
    }

    function forgetProfile(uuid: string): void {
        nm(["connection", "delete", "uuid", uuid]);
    }

    // kind: "wireguard" | "openvpn" (the latter needs networkmanager-openvpn)
    function importVpn(kind: string, path: string): void {
        nm(["connection", "import", "type", kind, "file", path]);
    }

    // ip: { method: "auto"|"manual", address, gateway, dns } — strings as nmcli takes them.
    function saveIp(uuid: string, ip: var, reapplyDevice: string): void {
        const args = ["connection", "modify", "uuid", uuid, "ipv4.method", ip.method];
        if (ip.method === "manual")
            args.push("ipv4.addresses", ip.address, "ipv4.gateway", ip.gateway);
        else
            args.push("ipv4.addresses", "", "ipv4.gateway", "");
        args.push("ipv4.dns", ip.dns, "ipv4.ignore-auto-dns", ip.dns !== "" ? "yes" : "no");
        nm(args, () => {
            if (reapplyDevice !== "")
                nm(["device", "reapply", reapplyDevice]);
        });
    }

    // Reads the IPv4 settings of a profile; calls back with the shape saveIp
    // takes, plus `portalMode`.
    function loadIp(uuid: string, callback: var): void {
        reader.createObject(root, {
            command: ["nmcli", "-t", "-f", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,connection.dns-over-tls", "connection", "show", "uuid", uuid],
            callback: callback,
            running: true
        });
    }

    // Portal mode, per profile: use the network's own DNS in plain text.
    // This machine's resolved setup (global DNS-over-TLS + DNSSEC to fixed
    // servers) cannot resolve a captive portal's login host. Turning the mode
    // on disables DoT and DNSSEC for that link and routes all lookups ("~.")
    // to the DNS server the network handed out. Lookups on that network are
    // then unencrypted until the mode is switched off again.
    function setPortalMode(uuid: string, on: bool, reapplyDevice: string): void {
        const search = on ? "~." : "";
        nm(["connection", "modify", "uuid", uuid, "connection.dns-over-tls", on ? "no" : "default", "connection.dnssec", on ? "no" : "default", "ipv4.dns-search", search, "ipv6.dns-search", search], () => {
            if (reapplyDevice !== "")
                nm(["device", "reapply", reapplyDevice]);
        });
    }

    function openPortal(): void {
        Quickshell.execDetached(["xdg-open", "http://neverssl.com"]);
    }

    // Runs `nmcli <args>`, records stderr on failure, then refreshes.
    function nm(args: list<string>, then: var): void {
        lastError = "";
        busy = true;
        runner.createObject(root, {
            command: ["nmcli", ...args],
            then: then ?? null,
            running: true
        });
    }

    function refresh(): void {
        if (devProc.running || profProc.running) {
            _dirty = true;
            return;
        }
        devProc.running = true;
        profProc.running = true;
        radioProc.running = true;
        if (wifi)
            wifiProc.running = true;
    }

    property bool _dirty: false

    // nmcli -t separates fields with ':' and escapes literal ones as '\:'.
    function _fields(line: string): list<string> {
        const out = [""];
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length)
                out[out.length - 1] += line[++i];
            else if (c === ":")
                out.push("");
            else
                out[out.length - 1] += c;
        }
        return out;
    }

    function _parseDevices(text: string): void {
        const out = [];
        for (const block of text.split("\n\n")) {
            const d = { device: "", type: "", state: "", connection: "", mac: "", ip4: [], gateway: "", dns: [], ip6: [] };
            for (const line of block.split("\n")) {
                const i = line.indexOf(":");
                if (i < 0)
                    continue;
                const key = line.slice(0, i).replace(/\[\d+\]$/, "");
                const val = line.slice(i + 1).replace(/\\:/g, ":");
                if (val === "" || val === "--")
                    continue;
                switch (key) {
                case "GENERAL.DEVICE": d.device = val; break;
                case "GENERAL.TYPE": d.type = val; break;
                case "GENERAL.STATE": d.state = val.replace(/^\d+ \((.*)\)$/, "$1"); break;
                case "GENERAL.CONNECTION": d.connection = val; break;
                case "GENERAL.HWADDR": d.mac = val; break;
                case "IP4.ADDRESS": d.ip4.push(val); break;
                case "IP4.GATEWAY": d.gateway = val; break;
                case "IP4.DNS": d.dns.push(val); break;
                case "IP6.ADDRESS": d.ip6.push(val); break;
                }
            }
            if (d.device !== "")
                out.push(d);
        }
        devices = out;
    }

    function _parseProfiles(text: string): void {
        profiles = text.split("\n").filter(l => l !== "").map(l => {
            const f = _fields(l);
            return { name: f[0], uuid: f[1], type: f[2], autoconnect: f[3] === "yes", active: f[4] === "yes", device: f[5] ?? "" };
        });
    }

    // Per-SSID radio details from the last scan (no rescan is triggered):
    // { "<ssid>": { bands: ["2.4", "5"], bssid, channel, rate } }, where
    // bssid/channel/rate describe the access point in use, else the strongest.
    property var wifiDetails: ({})

    function band(mhz: int): string {
        return mhz >= 5925 ? "6" : mhz >= 4900 ? "5" : "2.4";
    }

    function _parseWifi(text: string): void {
        const out = {};
        for (const line of text.split("\n")) {
            if (line === "")
                continue;
            // IN-USE:SSID:BSSID:FREQ:CHAN:RATE:SIGNAL
            const f = _fields(line);
            const ssid = f[1];
            if (ssid === "")
                continue;
            const d = out[ssid] ?? (out[ssid] = { bands: [], bssid: "", channel: "", rate: "", _best: -1 });
            const b = band(parseInt(f[3]));
            if (!d.bands.includes(b))
                d.bands.push(b);
            const score = f[0] === "*" ? 1000 : parseInt(f[6]);
            if (score > d._best) {
                d._best = score;
                d.bssid = f[2];
                d.channel = f[4];
                d.rate = f[5];
                d.band = b;
            }
        }
        for (const k in out)
            out[k].bands.sort((a, b) => parseFloat(a) - parseFloat(b));
        wifiDetails = out;
    }

    function _finished(): void {
        if (devProc.running || profProc.running)
            return;
        if (_dirty) {
            _dirty = false;
            refresh();
        }
    }

    Process {
        id: devProc
        command: ["nmcli", "-t", "-f", "GENERAL.DEVICE,GENERAL.TYPE,GENERAL.STATE,GENERAL.CONNECTION,GENERAL.HWADDR,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS", "device", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._parseDevices(text);
                root._finished();
            }
        }
    }

    Process {
        id: profProc
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,AUTOCONNECT,ACTIVE,DEVICE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._parseProfiles(text);
                root._finished();
            }
        }
    }

    Process {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,BSSID,FREQ,CHAN,RATE,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: root._parseWifi(text)
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "-t", "-f", "WIFI,WWAN", "radio"]
        stdout: StdioCollector {
            // Airplane mode = every radio NetworkManager knows about is off.
            onStreamFinished: root.airplane = !text.trim().split(":").includes("enabled")
        }
    }

    // Any NetworkManager change → refresh (debounced).
    Process {
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: debounce.restart()
        }
    }

    Timer {
        id: debounce
        interval: 300
        running: true // initial load
        onTriggered: root.refresh()
    }

    Component {
        id: runner

        Process {
            id: proc

            property var then: null

            stderr: StdioCollector {
                id: err
            }
            onExited: code => {
                root.busy = false;
                if (code !== 0)
                    root.lastError = err.text.trim() || ("nmcli exited with " + code);
                else if (proc.then)
                    proc.then();
                root.refresh();
                proc.destroy();
            }
        }
    }

    Component {
        id: reader

        Process {
            id: proc

            property var callback: null

            stdout: StdioCollector {
                onStreamFinished: {
                    const v = {};
                    for (const line of text.split("\n")) {
                        const i = line.indexOf(":");
                        if (i > 0)
                            v[line.slice(0, i)] = line.slice(i + 1).replace(/\\:/g, ":");
                    }
                    proc.callback({
                        method: v["ipv4.method"] === "manual" ? "manual" : "auto",
                        address: v["ipv4.addresses"] ?? "",
                        gateway: v["ipv4.gateway"] ?? "",
                        dns: v["ipv4.dns"] ?? "",
                        portalMode: v["connection.dns-over-tls"] === "0"
                    });
                    proc.destroy();
                }
            }
        }
    }

    // Surface Wi-Fi connection failures reported by Quickshell.Networking.
    Instantiator {
        model: root.wifiNetworks

        Connections {
            required property var modelData
            target: modelData

            function onConnectionFailed(reason) {
                root.lastError = modelData.name + ": " + ConnectionFailReason.toString(reason);
            }
        }
    }
}
