<div align="center">

<img src="docs/smoke-desktop.jpg" width="880" alt="Smoke deck: poster clock, glass chips and three glass capsules on the bottom edge">

<br>

**Smoke deck: a black-glass desktop for Arch Linux · Hyprland · Quickshell (with Caelestia underneath)**

<sub>Everything floats. The wallpaper glows through; the iridescent sweep marks what is focused.</sub>

</div>

<br>

Obsidian desk keeps [Caelestia](https://github.com/caelestia-dots/shell) installed (it still
draws the wallpaper, runs the idle timer and provides its dashboard) and runs **onyx** beside
it: a companion [Quickshell](https://quickshell.org) config (`qs -c onyx`) that owns everything
you look at all day. Since December 2026 the look is **Smoke deck**: no top bar, three glass
capsules on the bottom edge, a poster clock on the desktop, blur behind every shell surface,
and a dark Tokyo Night palette for the terminal and apps.

<br>

<div align="center">
<table>
<tr>
<td align="center" width="50%">
<img src="docs/smoke-launcher.jpg" alt="Launcher"><br>
<sub><b>Launcher</b> · tap Super · rises from the deck, best match next to the input</sub>
</td>
<td align="center" width="50%">
<img src="docs/smoke-lock.jpg" alt="Lock screen"><br>
<sub><b>Lock</b> · Super+L · one centred column over the wallpaper</sub>
</td>
</tr>
<tr>
<td align="center" width="50%">
<img src="docs/smoke-popout.jpg" alt="A hover menu above the deck"><br>
<sub><b>Deck</b> · every item has a hover menu that opens upward</sub>
</td>
<td align="center" width="50%">
<img src="docs/smoke-power.jpg" alt="Power menu"><br>
<sub><b>Power menu</b> · Super+Esc · lock, sleep, log out, reboot, power off</sub>
</td>
</tr>
<tr>
<td align="center" width="50%">
<img src="docs/smoke-files.jpg" alt="Thunar as dark Tokyo Night glass"><br>
<sub><b>Apps</b> · dark Tokyo Night; the file manager and small tools are glass</sub>
</td>
<td align="center" width="50%">
<img src="docs/smoke-picker.jpg" alt="Wallpaper picker"><br>
<sub><b>Wallpaper picker</b> · Super+Shift+W · a strip of sheared thumbnails</sub>
</td>
</tr>
</table>
</div>

<br>

The shell uses a fixed dark palette (`Scheme.glass`, on by default; set `"glass": false` in
`~/.config/onyx/config.json` to follow `caelestia scheme` again). Apps follow
`scheme/smoke-dark.txt`, applied by `scheme/apply-smoke.py`; the terminal palette is set by
`terminal/tokyonight.py`. Neither changes with the wallpaper.

---

## What you get

| Surface | |
|---|---|
| **Deck** | Three glass capsules on the bottom edge. Left: power (in the corner), battery, brightness, audio, bluetooth, wifi, cpu/mem, notifications, tray. Middle: Arch mark, workspaces (round chips with app icons; the active one is an iridescent pill), clock. Right: now playing and the focused window. Every item has a hover menu that opens upward. Unpinned, the deck hides below the edge. |
| **Desktop** | The time as a poster in the top-left corner, with glass chips for cpu, memory and temperature, a now-playing card and a compact pacman updates card under it. |
| **Lock** | `WlSessionLock` + PAM with fingerprint support. The wallpaper dimmed, one centred column: clock, date, weather and battery chips, now playing, and a password capsule with your picture. Unlocking dissolves into the desktop in about a quarter of a second. |
| **Power menu** | The desktop dimmed and blurred with one glass sheet: lock · sleep · log out · reboot · power off. Each action has its own accent; reboot and power off need a hold. |
| **Launcher** | Tap Super. A glass sheet rises from the deck with the list upside down, so the best match sits next to the input. Apps, `>` actions, `=` calculator. |
| **Wallpaper picker** | A strip of sheared thumbnails over a blurred desktop, driven by `caelestia wallpaper`. |
| **Notifications** | onyx is the notification daemon: glass cards at the top centre, actions as pills, DND, history in the bell menu. |
| **Windows** | Blur 8×3, 22 px corners, soft shadow, 2 px iridescent gradient border on the focused window. |
| **Terminal** | foot in Tokyo Night on a darker ground (`11121d`), 90 % opaque with blur behind it. |
| **Apps** | Dark Tokyo Night for everything that follows `caelestia scheme` (GTK, Qt, Firefox chrome, btop). Thunar and a list of small utilities are glass through a Hyprland opacity rule. |
| **Boot splash** | An Onyx Plymouth theme: near-black, Arch mark, hairline progress (not yet restyled). |

## Keys

| | |
|---|---|
| `Super` (tap) | launcher |
| `Super + L` | lock (after `enable-lock.sh`) |
| `Super + Esc` · `Ctrl + Alt + Del` | session screen |
| `Super + Shift + B` | pin / unpin the bar |
| `Super + Shift + W` | wallpaper picker |
| `Super + Ctrl + Space` | Caelestia's own launcher |
| `Super + Ctrl + L` | Caelestia's own lock |

Inside the session screen: `←` `→` or `Tab` move, `Enter` or `Space` activates, `l s o r p` jump
straight to an action, hold for reboot and power off, `Esc` backs out.

Everything is also reachable over IPC:

```sh
qs -c onyx ipc call bar pin|unpin|toggle
qs -c onyx ipc call lock lock
qs -c onyx ipc call session toggle
qs -c onyx ipc call launcher toggle
qs -c onyx ipc call wallpaper toggle
```

## Install

```sh
./install.sh
```

Idempotent, run as your user. Everything it replaces is backed up under
`~/.local/state/caelestia/backups/obsidian-<date>/`. The few root-only steps are printed at
the end (`pacman -S inter-font`, copying the scheme into the CLI's data dir,
`papirus-folders -C grey`). Run them, then run `./install.sh` again to finish with
`caelestia scheme set -n onyx -f obsidian -m dark`.

Run `./install.sh` again after every `caelestia-cli` update: the scheme lives inside the
package's data directory and is lost on upgrade.

Optional, for the boot splash:

```sh
qs -p plymouth/render-logo.qml      # renders the logo (already committed)
sudo bash plymouth/install.sh       # theme, hook, `splash`, initramfs and GRUB
```

## The lock, read before binding it

A session lock that cannot unlock is a hard lockout. `install.sh` therefore leaves Super+L, the
idle timeout and the login lock on Caelestia's lock, and ships the companion lock with a 30 s
debug auto-unlock (`lockDebugAutoUnlockSec` in `~/.config/onyx/config.json`).

1. Open a second TTY (`Ctrl+Alt+F3`) and log in, so a stuck lock can be killed with
   `pkill -f "qs -c onyx"`.
2. `qs -c onyx ipc call lock lock`, type a wrong password (it shakes), then the right one.
   Repeat three times, on every monitor. `qs -p ~/.config/quickshell/onyx/LockHarness.qml`
   shows the same surface in a plain window with real PAM for visual checks.
3. `./enable-lock.sh` turns the auto-unlock off and moves the idle action, Super+L and the
   login lock to the companion lock. Caelestia's lock moves to Super+Ctrl+L and Super+Alt+L
   stays the dots' restore-lock. `./enable-lock.sh --undo` reverts all of it.

Once verified, onyx starts locked, so the lock screen is the first frame of every login.

## Settings

`~/.config/onyx/config.json` is watched and applies live:

| Key | |
|---|---|
| `reducedMotion` | zero-duration animations everywhere |
| `barPinned` | deck always visible and reserving its strip on the bottom edge (default) or hidden below the edge |
| `glass` | fixed black-glass palette for the shell (default `true`); `false` follows `caelestia scheme` |
| `updatesIntervalMin` · `updatesOnBattery` | update check cadence |
| `wallpaper.{dir,shown,height,shear,keepOpen}` | picker |
| `widgetsEnabled` · `widgets.{clock,system,vitals,updates}` | desktop cards |
| `perfCommand` · `updatesCommand` · `logoutCommand` | what the cards and the session screen run |
| `notifTimeoutMs` · `notifPopupsMax` · `trayHidden` | notifications and tray |
| `lock.{hideNotifs,use24h,showWeather,showMedia,dotField}` | lock surface |

Caelestia keeps its dashboard, sidebar and launcher on their own keybinds. Its bar
(`bar.excludedScreens`), right-edge OSD (`osd.enabled: false`) and sidebar hover
(`sidebar.showOnHover: false`) are off, and its tray lives in the onyx bar.

## Layout

```
install.sh / uninstall.sh / enable-lock.sh / desk-restart.sh / lib.sh
caelestia/shell.json  caelestia/cli.json          merged into ~/.config/caelestia (your extra keys are kept)
caelestia/templates/gtk.css                        rendered by the CLI into ~/.local/state/caelestia/theme/gtk.css
caelestia/hooks/post-scheme.sh                     cli.json postHook: Graphite icons, Papirus grey folders, dconf gtk/icon theme
caelestia/override/                                disables Caelestia's notification server
icons/graphite-generate.py                         ~/.local/share/icons/Graphite: monochrome line icons from the live scheme
scheme/dark.txt                                    <scheme_data_dir>/onyx/obsidian/dark.txt  (needs sudo)
quickshell/onyx/                                   ~/.config/quickshell/onyx  (bar/ lock/ session/ launcher/ widgets/ services/ …)
onyx/config.json                                   ~/.config/onyx/config.json
hypr/obsidian.lua  hypr/hypr-vars.lua  hypr/hypr-user.lua   ~/.config/caelestia/ (Lua dots); hypr/obsidian.conf for classic configs
thunar/apply.sh                                    xfconf: details view, hidden menubar (Ctrl+M), location entry, thumbnails
firefox/userChrome.css  firefox/apply.sh          scheme-rendered browser chrome, linked into every Firefox profile
terminal/                                          fish user-config (fzf keys, bat, h <cmd>), fzf/starship templates, foot tweaks
plymouth/                                          Onyx boot splash theme and installer
docs/                                              screenshots and the palette used in this README
```

## Revert

```sh
./uninstall.sh            # restores the latest obsidian-* backup
./uninstall.sh <backup>   # or a specific one
```

`desk-restart` reloads Hyprland and restarts both shells. It refuses to run while the
companion lock is engaged. There is no watchdog: if a shell dies, run this.

## Under the hood

- Widgets sit on the `bottom` layer rather than `background`, so Caelestia's wallpaper layer
  cannot cover them when the shell restarts.
- Game mode (Caelestia) hides the bar, hot zone and widgets. The state is read on start, on
  `configreloaded` and on each hot-zone contact. Nothing polls.
- Glass is a translucent fill in QML plus a Hyprland layer rule (`blur`, `ignore_alpha = 0.5`)
  for the onyx layers; no QML effects run on always-visible surfaces. The lock has no compositor
  blur behind it, so it uses a stronger tint over its own copy of the wallpaper.
- GTK 3 windows without client-side decorations have no alpha channel, so Thunar's glass is a
  Hyprland opacity rule (`glass_apps` in `hypr/obsidian.lua`), not CSS.
- Colour roles are exposed as `Scheme.fgSurface` instead of `onSurface`: a QML property that
  starts with `on` plus a capital letter is parsed as a signal handler.
- onyx locks on login only on the first load of the process. A hot reload (any file edit under
  the config dir) carries a `PersistentProperties` flag across and leaves the session alone.
- `~/.config/foot/foot.ini` carries the Tokyo Night colours and alpha 0.90. It is a dots-owned
  file, so `caelestia update` may reset it; `python3 terminal/tokyonight.py` puts them back.

<br>

<div align="center"><sub>Wallpaper in the screenshots: black sand by Adrien Olichon on Unsplash.</sub></div>
