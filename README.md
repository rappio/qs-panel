# qs-panel

A desktop bar and set of popups for [Hyprland](https://hyprland.org), written
in QML for [Quickshell](https://quickshell.org). It replaces a status bar such
as waybar or wayle with one process that also handles notifications, OSDs,
Bluetooth pairing and the power menu.

It was built for one setup (an Arch Linux laptop with Hyprland and a Tokyo
Night theme), so a few parts assume laptop hardware: battery, backlight, an
internal screen named `eDP-1`, and an NVIDIA GPU for the GPU popup. Without an
optional tool, the feature that uses it is unavailable.

## Features

- **Bar**: workspaces with app icons, focused window title, keyboard layout,
  CPU, GPU, battery, brightness, volume, network, Bluetooth, system tray,
  clock and notifications. It runs on every screen.
- **Popups** for each module:
  - Sound: default output and input devices, per-app volume, media controls.
  - Network: Wi-Fi, wired devices, saved profiles with IP/DNS editing, VPN, and
    a "portal mode" for captive-portal logins.
  - Bluetooth, including a pairing agent with confirmation prompts.
  - Brightness, battery and power profile, GPU state.
  - Night light (`hyprsunset`): always on, on a schedule, or from sunset to sunrise.
  - Clock with a calendar and world clocks.
  - **Displays**: layout and per-screen mode, scale, rotation and adaptive sync,
    with a 15 s "keep or revert" safety net (see [Displays](#displays)).
- **Notifications**: popups, a notification center, Do Not Disturb, and muting
  per app.
- **OSD** for volume, microphone, brightness, headphones being connected or
  disconnected (Bluetooth and 3.5 mm), keyboard layout switches and
  Caps Lock.
- **Indicators** for screen sharing and microphone use, shown only while active.
- **Idle inhibit** toggle that keeps working while a window is fullscreen.
- **Power menu**: displays, lock, suspend, log out, reboot, power off.
- **IPC** for keybindings (see [IPC](#ipc)).

## Requirements

- Hyprland, and Quickshell 0.3 built against your installed Qt
- Fonts: Noto Sans (bar labels) and CaskaydiaCove Nerd Font (icons, popups)
- NetworkManager, PipeWire with WirePlumber, BlueZ, UPower,
  power-profiles-daemon, systemd
- `brightnessctl`, `hyprsunset`, `hyprshutdown`, `notify-send`, `wl-clipboard`,
  `python-gobject` (Bluetooth pairing agent)
- Optional:
  - `asusctl`: battery charge limit on ASUS laptops
  - `cardwire` and `nvidia-smi`: details in the GPU popup
  - `pavucontrol`: the Mixer button

## Install

These steps are for Arch Linux; other distributions have packages with
similar names.

1. Install the dependencies:

   ```sh
   sudo pacman -S --needed quickshell networkmanager pipewire wireplumber \
       bluez bluez-utils upower power-profiles-daemon brightnessctl \
       hyprsunset hyprshutdown libnotify wl-clipboard python-gobject \
       noto-fonts ttf-cascadia-code-nerd
   sudo pacman -S --needed pavucontrol     # optional: Mixer button
   ```

2. Enable the services the panel talks to, if they aren't running yet:

   ```sh
   sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon
   ```

3. Clone the panel into Quickshell's config directory. You can also clone it
   anywhere and symlink it to `~/.config/quickshell/panel`.

   ```sh
   git clone https://github.com/rappio/qs-panel ~/.config/quickshell/panel
   ```

4. Stop your current bar and notification daemon (waybar, mako, dunst,
   swaync, ...) and remove them from your autostart. Only one program can be
   the notification server, so the panel's notifications stay inactive while
   another one runs.

5. Start the panel and try it:

   ```sh
   qs -c panel
   ```

6. Start it with Hyprland: in `hyprland.conf` add the line below, or the same
   command in your autostart if you use the Lua config.

   ```ini
   exec-once = qs -c panel
   ```

7. Optional: bind panel actions to keys, for example:

   ```ini
   bind = SUPER, N, exec, qs -c panel ipc call notifications toggle
   bind = SUPER, Escape, exec, qs -c panel ipc call power menu
   ```

   [IPC](#ipc) lists all commands.

8. Optional: show Caps Lock in the keyboard pill and the OSD. Hyprland sends no
   event for it, so bind the key itself. The bind fires on release, when the new
   state is set, and still passes the key on:

   ```ini
   bindrnil = , Caps_Lock, exec, qs -c panel ipc call keyboard caps
   ```

   Or in a Lua config:

   ```lua
   hl.bind("Caps_Lock", hl.dsp.exec_cmd("qs -c panel ipc call keyboard caps"),
       { release = true, non_consuming = true, ignore_mods = true, locked = true })
   ```

To update, run `git -C ~/.config/quickshell/panel pull`. A running panel
reloads the changed files by itself.

### Development

```sh
qs -p .                         # run from the repository
QSP_BAR_EDGE=top qs -p .        # bar on the top edge, e.g. beside another bar
dbus-run-session -- qs -p .     # test notifications without stopping your daemon
```

Quickshell reloads the config when a file changes. Qt logs a harmless
`qt.qpa.wayland.textinput` warning when focus leaves a popup with a text field.
It can only be silenced at launch:

```sh
qs -c panel --log-rules 'qt.qpa.wayland.textinput.warning=false'
```

## Using the bar

Left click opens a module's popup. Other actions:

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

Clicking the keyboard pill switches to the next layout. It turns red while Caps
Lock is on (needs the keybind from [install step 8](#install)).

## Displays

Power menu → **Displays** sets the layout (laptop only, external only, extend
left or right, mirror) and each screen's resolution, refresh rate, scale,
rotation and adaptive sync. A change applies at once and reverts after 15
seconds unless you press **Keep**, so a mode your screen can't show never
leaves you without a picture.

The popup drives `hypr/display_policy.lua`, a small module for Hyprland's Lua
config (`hyprland.lua`). The module applies the saved layout at startup and
whenever a monitor is plugged in or removed. Without it the popup lists your
screens, but changes have no effect. To install it, copy it next to your
config:

```sh
cp ~/.config/quickshell/panel/hypr/display_policy.lua ~/.config/hypr/
```

Copy it rather than symlink it. Hyprland reloads when a config file changes,
and git briefly removes files during a pull or checkout. A reload in that
moment fails, and the module stays unloaded until the next reload. Copy it
again after updates.

Then add to `hyprland.lua`:

```lua
require("display_policy")

-- optional: a key that turns the laptop screen on/off
hl.bind("XF86Display", function() laptop_screen_toggle() end, { locked = true })
```

- With nothing saved, the laptop screen is off while an external monitor is
  connected, and on otherwise.
- The internal screen is the first `eDP-*`, `LVDS-*` or `DSI-*` output.
- Settings are saved to `~/.config/hypr/display_prefs.lua`, keyed by each
  monitor's description, so they follow the monitor to any port. The popup
  rewrites that file on every Keep, so hand edits get overwritten.
- External monitors are placed left to right from x=0. In Extend, the laptop
  screen goes to their left or right.
- Errors from the module go to `~/.cache/display_policy.log`.

## Settings

Settings live in `~/.local/state/quickshell/by-shell/qs-panel/settings.json`.
The file is created on first run and reloaded when edited. The popups write
most of these:

- `sunsetMode` (`off` | `on` | `schedule` | `sun`), `sunsetTemperature`,
  `sunsetGamma`, `sunsetFrom`, `sunsetTo`, `latitude`, `longitude`: night light
- `timezones`: world clocks (IANA names such as `Europe/Paris`)
- `batteryLow`, `batteryCritical`: warning levels in percent (default 20 and 10)
- `mutedApps`: apps whose notifications show no popup
- `audioDeviceOsd`: OSD when headphones connect or disconnect (default on)
- `audioPauseOnDisconnect`: pause media players when the headphones in use
  disconnect (default off)

Colours, fonts and sizes are in `config/Theme.qml`. The bar sits at the bottom
by default; set `QSP_BAR_EDGE=top` to move it to the top.

## IPC

Bind these to keys in Hyprland. Use `qs -c panel` for an installed panel, or
`qs -p .` from the repository:

```sh
qs -c panel ipc call keyboard next            # switch layout and show the OSD
qs -c panel ipc call keyboard osd             # show the layout OSD only
qs -c panel ipc call keyboard caps            # re-read Caps Lock and show it (bind to the key)
qs -c panel ipc call network toggle           # open/close the network panel
qs -c panel ipc call network open vpn         # wifi | devices | saved | vpn
qs -c panel ipc call notifications toggle     # notification center (also: clear)
qs -c panel ipc call dnd toggle               # Do Not Disturb (also: on, off, status)
qs -c panel ipc call power menu               # power menu
qs -c panel ipc call popup toggle clock       # brightness | bluetooth | audio | nightlight | clock | battery | gpu | displays
qs -c panel ipc call displays layout extend   # laptop | external | extend | mirror (previewed)
qs -c panel ipc call displays keep            # keep the previewed change (also: revert, status)
```

## Switching between this panel and wayle

If you use [wayle](https://github.com/wayle-rs/wayle) and want to keep it as a
fallback, `scripts/panel-launch` starts whichever of the two is selected. Use
it as the session's bar command. `scripts/panel-switch` changes the selection
and swaps the running bar:

```sh
scripts/panel-switch qs        # use this panel (now and at login)
scripts/panel-switch wayle     # back to wayle
scripts/panel-switch toggle
scripts/panel-switch status
scripts/panel-switch qs --no-restart   # only from the next login
```

## Project layout

- `shell.qml`: entry point (one bar per screen, OSD, popups, IPC handlers)
- `config/`: theme, app icon table and user settings
- `services/`: singletons holding state (keyboard, audio, brightness, network,
  notifications, CPU, GPU, night light, idle inhibit, power, battery,
  Bluetooth agent, screen sharing, displays)
- `bar/`: the bar and its modules
- `popups/`: the popups, notification center and power menu
- `osd/`: on-screen display
- `ui/`: shared controls
- `icons/`: monochrome app logos (see `icons/README.md`)
- `hypr/display_policy.lua`: Hyprland module behind the Displays popup
- `scripts/bt-agent`: BlueZ pairing agent; its prompts show in the pairing dialog
- `scripts/panel-shutdown`: logout/reboot/power-off wrapper that runs outside
  the panel's cgroup, so closing the panel doesn't cancel it
- `scripts/panel-launch`, `scripts/panel-switch`: choose between this panel and wayle

## Notes

- The layout OSD shows only manual switches. Layout changes within 300 ms of a
  focus change are treated as per-window layout switching
  (`hyprland-per-window-layout`) and ignored.
- Wi-Fi uses `Quickshell.Networking`. Device details, saved profiles, IP/DNS
  editing and VPN use `nmcli`.
- Portal mode (lock button in the network popup header, or per profile under
  Saved) turns off DNS-over-TLS and DNSSEC for that connection and uses the
  network's own DNS, so captive-portal logins resolve. Lookups on that network
  are unencrypted while it is on.
- 3.5 mm headphones are noticed when the built-in card's Headphones output
  appears or disappears, as with ALSA UCM profiles. A card that keeps one
  output and only switches ports shows no OSD for the jack.
- Do Not Disturb also mutes Slack and Teams playback streams.
- The Bluetooth pairing agent registers as BlueZ's default agent, so it takes
  over from `blueman-applet` while the panel runs.
- The GPU pill reads only the card's runtime power state from sysfs.
  `cardwire` and `nvidia-smi` run only while the GPU popup is open
  (`nvidia-smi` only when the card is already awake), so the panel never wakes
  a sleeping discrete GPU.
- The microphone pill ignores level meters and monitor captures.
- Muted apps' notifications still reach the notification center, and critical
  ones still pop up.

## License

MIT, see `LICENSE`. The app icons come from wayle, Simple Icons, Tabler Icons
and Lucide under their own licenses; see `icons/README.md`.
