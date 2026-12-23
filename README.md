# qs-panel

Quickshell panel for Hyprland, replacing wayle on this laptop.

## Requirements

- Quickshell 0.3 (built against the installed Qt) on Hyprland
- Fonts: Noto Sans (bar labels) and CaskaydiaCove Nerd Font (icons, popups)
- NetworkManager (`nmcli`), PipeWire, BlueZ, UPower, power-profiles-daemon
- `brightnessctl`, `hyprsunset`, `hyprshutdown`, `notify-send`, `python-gobject`
- Optional: `asusctl` (battery charge limit), `cardwire` and `nvidia-smi`
  (GPU popup), `pavucontrol` (Mixer button)

## Run

```sh
qs -p .                       # from this directory
QSP_BAR_EDGE=top qs -p .      # top edge, to run beside wayle during development
```

Qt logs a harmless `qt.qpa.wayland.textinput` warning whenever keyboard focus
leaves a popup that has a text field. It can only be silenced at launch:

```sh
qs -c panel --log-rules 'qt.qpa.wayland.textinput.warning=false'
```

Once installed as `~/.config/quickshell/panel` (symlink to this repo), use `qs -c panel`.

## Switching with wayle

`scripts/panel-launch` starts this panel or wayle, whichever is selected; use
it as the session's bar command. `scripts/panel-switch` changes the selection
and swaps the running bar:

```sh
scripts/panel-switch qs        # use this panel (now and at login)
scripts/panel-switch wayle     # back to wayle
scripts/panel-switch toggle
scripts/panel-switch status
scripts/panel-switch qs --no-restart   # only from the next login
```

## Bar

Left: power menu, workspaces, window title, night light, idle inhibit.
Centre: keyboard layout. Right: screen sharing and microphone (only while in
use), brightness, battery, CPU, GPU, Bluetooth, network, volume, tray, clock,
notifications.

Left click opens the module's popup. Other actions:

| Module | Right click | Scroll |
|---|---|---|
| Night light | on/off | |
| Microphone | mute the microphone | |
| Brightness | | step up/down |
| Battery | next power profile | |
| Bluetooth | adapter on/off | |
| Volume | mute | volume |
| Tray icon | menu (middle click: secondary action) | |
| Notifications | Do Not Disturb | |

Clicking the keyboard pill switches to the next layout.

## Settings

`~/.local/state/quickshell/by-shell/qs-panel/settings.json`, created on first
run and reloaded when edited. The popups write most of these:

- `sunsetMode` (`off` | `on` | `schedule` | `sun`), `sunsetTemperature`,
  `sunsetGamma`, `sunsetFrom`, `sunsetTo`, `latitude`, `longitude` – night light
- `timezones` – world clock (IANA names)
- `batteryLow`, `batteryCritical` – warning levels in percent
- `mutedApps` – apps whose notifications show no popup

Colours, fonts and sizes are in `config/Theme.qml`.

## IPC

```sh
qs -p . ipc call keyboard next            # switch layout and show the OSD
qs -p . ipc call keyboard osd             # show the layout OSD only
qs -p . ipc call network toggle           # open/close the network panel
qs -p . ipc call network open vpn         # wifi | devices | saved | vpn
qs -p . ipc call notifications toggle     # notification center (also: clear)
qs -p . ipc call dnd toggle               # Do Not Disturb (also: on, off, status)
qs -p . ipc call power menu               # power menu
qs -p . ipc call popup toggle clock       # brightness | bluetooth | audio | nightlight | clock | battery | gpu | displays
qs -p . ipc call displays layout extend   # laptop | external | extend | mirror (previewed)
qs -p . ipc call displays keep            # keep the previewed change (also: revert, status)
```

## Layout

- `shell.qml` – entry point: one bar per screen, OSD, popups, IPC handlers
- `config/` – theme and user settings (`~/.local/state/quickshell/by-shell/qs-panel/settings.json`)
- `services/` – singletons holding state (keyboard, audio, brightness, network,
  notifications, CPU, GPU, night light, idle inhibit, power, battery, bluetooth agent,
  screen sharing, displays)
- `bar/` – bar and its modules
- `icons/` – monochrome app logos for workspaces and the window title (from wayle; see `icons/README.md`)
- `osd/` – on-screen display (layout, volume, microphone, brightness)
- `popups/` – network, brightness, sound, bluetooth (+ pairing dialog), battery, GPU, night light,
  clock/calendar/world time, notification popups and center, power menu, displays
- `scripts/bt-agent` – BlueZ pairing agent (needs `python-gobject`); prompts show in the pairing dialog
- `scripts/panel-launch`, `scripts/panel-switch` – choose between this panel and wayle
- `scripts/panel-shutdown` – logout/reboot/poweroff wrapper that detaches from the panel's cgroup
- `ui/` – shared controls

## Notes

- The layout OSD shows only manual switches. Layout changes that follow a window
  focus change within 300 ms are treated as `hyprland-per-window-layout` and ignored.
- `services/Net.qml` uses `Quickshell.Networking` for Wi-Fi and `nmcli` for
  device details, saved profiles, IP/DNS editing and VPN.
- Portal mode (lock button in the network panel header, or per profile under
  Saved) turns off DNS-over-TLS and DNSSEC for that connection and routes
  lookups to the network's own DNS, so captive-portal logins resolve. Lookups on
  that network are unencrypted while it is on.
- Do Not Disturb also mutes Slack/Teams playback streams, replacing `wayle-dnd`.
- Only one process can own `org.freedesktop.Notifications`. While wayle runs,
  this panel's notification server stays inactive; test it in isolation with
  `dbus-run-session -- qs -p .`.
- Battery warnings are sent as notifications at `batteryLow` (20%) and
  `batteryCritical` (10%) from the settings file. The charge limit uses
  `asusctl battery limit`.
- The pairing agent registers itself as BlueZ's default agent, so it takes over
  from `blueman-applet` while the panel runs.
- The GPU pill reads only the card's runtime power state from sysfs. `cardwire`
  and `nvidia-smi` run only while the GPU popup is open (`nvidia-smi` only when
  the card is already awake), so the panel never touches the card in the
  background.
- The screen-sharing pill follows Hyprland's `screencast` event; the microphone
  pill shows while an app records (level meters and monitor captures excluded).
- The bell on a notification mutes popups from that app (`mutedApps` in the
  settings file). Muted notifications still reach the notification center, and
  critical ones still pop up.
- Displays (power menu → Displays) sets the layout (laptop only, external only,
  extend, mirror) and each screen's mode, scale, rotation and adaptive sync. A
  change is applied live through `hyprctl eval 'display_preview(...)'` and
  reverts after 15 s unless kept. Keep writes `~/.config/hypr/display_prefs.lua`,
  which `~/.config/hypr/display_policy.lua` (part of the Hyprland config, not
  this repo) applies at startup and on monitor hotplug.
