# Alan-OS

![Alan-OS dark: two terminals with traffic-light buttons and matching colours](docs/screenshots/02-windows.jpg)

| Desktop | Search (Super+Space) | Light |
|---|---|---|
| ![Desktop](docs/screenshots/01-desktop.jpg) | ![Search](docs/screenshots/03-search.jpg) | ![Light variant](docs/screenshots/04-light.jpg) |


A macOS-inspired look for KDE Plasma 6 on Linux with slate glass menu bars and dock,
a teal accent, dot indicators under running apps, and a menu bar on every screen.
Light and dark variants, plus optional Omarchy-style and Mac-style shortcuts.

Alan-OS targets KDE Plasma 6 with KWin in a systemd user session. The desktop was tested on
CachyOS with Plasma 6.8 and Wayland. The dependency check and theme build also passed in a
Debian 13 container. You’ll need the Plasma and Breeze assets, the Qt D-Bus client, Python 3,
and ImageMagick 6 or 7. Some widgets and effects depend on the installed Plasma release.

```sh
git clone https://github.com/EvalAlan/alan-os.git && cd alan-os
./install.sh --check    # see what's missing
./install.sh --layout   # install, apply, and set up the menu bars + dock
```

## Install / re-apply

```sh
./install.sh                  # build, install and apply, keeping your current panels
./install.sh --layout         # also rebuild the menu bars and dock after confirmation
./install.sh --light          # use Alan-OS Light
./install.sh --dock           # also use Crystal Dock (installs it on Arch); replaces the bottom panel
./install.sh --check          # list what is missing, without installing
./install.sh --restore-panels # restore the original panels and keep the theme installed
./install.sh --uninstall      # remove Alan-OS and restore prior settings
```

The installer first lists any missing programs and the features that need them. On Arch-based systems it then
offers to install them with pacman. Without the needed ones it stops; without the others it carries on.
`--layout` also asks whether you want Crystal Dock, which comes from the AUR through paru or yay.

Afterwards **Alan-OS** also appears in System Settings → Colors & Themes → Global Theme.
Log out and back in for fonts and shortcuts.

## Change the look

Edit `palette.env` (dark) or `palette-light.env` (light): bar colour, accent, dock radius, transparency.
The Control Centre (Flex Hub) dark-mode switch flips between Alan-OS and Alan-OS Light.
`TOP_BAR_OPACITY` sets how much each screen's wallpaper tints its menu bar (lower = more colour). Then run `./install.sh` (or `./install.sh --light`). Both variants also appear as Global Themes, and Plasma's light/dark switching is pointed at them.

The default tray keeps Power visible; its popup can also block sleep and screen locking. Clipboard, media,
volume, Bluetooth, brightness and display controls are available from the tray's expand arrow.
The Alan-OS logo menu shows **Next Wallpaper** when `wallpaper-span` is available, and
**Pause Wallpaper Rotation** / **Resume Wallpaper Rotation** when the optional `wallpaper-span.timer` is installed.

**Software…** opens the first of CachyOS Package Installer and Discover that is installed. To choose another app, add a
line such as `software = shelly-ui` to `~/.config/alanos/launchers.conf`.
**Keyboard Shortcuts** appears when the optional Omarchy-style shortcuts are installed.

Alan-OS uses your distribution’s logo in the menu, in the splash screen, and on Crystal Dock’s
launcher. If the distro logo is unavailable, it uses KDE Plasma’s icon or a generic launcher icon.
To use your own logo, save it as `~/.config/alanos/logo.png` or `logo.svg`, then run `./install.sh`.

## What's in it

| Path | What |
|---|---|
| `palette.env` | colours and sizes |
| `src/dock.py` | adds the dock (`south-*`) and menu bar (`north-*`) backgrounds to Breeze's panel SVG |
| `src/tasks.py` | dock dots: grey running, dim minimised, accent focused, amber attention |
| `src/colors.py` | Alan-OS colour scheme generated from Breeze Dark |
| `src/terminals.py`, `setup/terminal-colors.sh` | matching colours for Ghostty, Konsole, kitty and Alacritty (Ghostty follows light/dark); `setup/terminal-colors.sh undo` |
| Power in the tray | always shown, so the power profile (Power Saver / Balanced / Performance) is one click away |
| `setup/crystal-dock/alanos-dock.service` | restarts Crystal Dock if it quits. A KWin script refreshes the dock's screen assignment when monitors disconnect or return |
| `setup/crystal-dock/build-patched.sh` | optional: rebuilds Crystal Dock (AUR) with a small patch so its Applications menu opens above the dock instead of covering it |
| `src/popups.py` | popups, notifications, volume/brightness OSDs and tooltips in rounded slate glass like the dock (`DIALOG_OPACITY`, `DIALOG_RADIUS`) |
| `src/icons.py` | Alan-OS icon theme based on Breeze or WhiteSur when installed. WhiteSur folders are recolored slate, Dolphin gets the slate folder instead of WhiteSur's Finder icon, and the WhiteSur cursor is optional. `build.sh` then adds the distro logo (`setup/logo.py --icons`) so WhiteSur's Apple logo never stands in for it |
| `src/aurorae.py` | window decoration: title bar in the window colour, soft shadow, red/amber/green buttons on the left |
| `lookandfeel/*/contents/splash` | startup splash: logo on slate with a thin progress bar |
| `effects/alanos_dockzoom` | KWin effect: apps grow out of the dock when they open, quick shrink-and-fade on close (replaces Scale) |
| `setup/modes.sh`, `setup/modes/` | Night Light, Focus mode, Game mode, wallpaper accent, Quick Look and Edit Dock (below); `setup/modes.sh undo` removes them |
| `setup/logo.py` | installs the chosen branding for the menu, splash, and icon theme |
| `setup/lib.sh`, `setup/uninstall.sh` | every setting Alan-OS changes is remembered first, so uninstall can put it back |
| `build.sh` | generates `build/` (Plasma theme `AlanOS`, colour scheme `AlanOS`) from the system Breeze files |
| `lookandfeel/org.alanos.desktop` | Global Theme: defaults + panel layout (`contents/layouts/…-layout.js`) |
| `setup/kwin-and-desktop.sh` | animations 25% faster, blur, rounded corners, genie minimise, shake cursor, hot corner, centred windows, Inter, Spotlight search, macOS screenshot keys |
| `widgets/` | bundled widgets: Alan-OS menu (one-colour distro logo + Apple-style system menu), window title (patched for Plasma 6.8, see `windowtitle-plasma-6.8.patch`), Launchpad, separator, Flex Hub |

## Night Light, Focus, Game mode and Quick Look

- **Night Light** warms the screen from sunset to sunrise. The Control Centre shows when it starts, and has a warmth
  slider. Its tile (or Super+Ctrl+N) warms the screen now, until sunrise; at night it turns Night Light off until
  the next sunset. Click again to go back to the schedule. Alan-OS sets 3400 K unless you've chosen a warmth yourself.
  The times come from your location; to type them in, use System Settings.
  If the desktop stutters for a second or two as it fades in or out, run
  `kscreen-doctor output.NAME.colorPowerTradeoff.preferAccuracy` for each monitor (`kscreen-doctor -o` lists them).
- **Focus mode** (the logo menu, or Super+Ctrl+D) silences notifications, hides the menu bars, brings your terminal
  forward and dims the other screens to 30%. Do it again to put everything back.
- **Game mode** starts by itself with a game from Steam or Lutris (so Battle.net games too): Performance power profile, no notifications, no wallpaper
  rotation (`wallpaper-span.timer`, if you have it). If a `llama-server` router has a model loaded, it offers to unload it.
  Launchers don't count, so Battle.net can stay open. To correct it, list program names in `~/.config/alanos/games.conf`,
  one per line, as `game = name` or `ignore = name` (`*` matches anything).
  To turn it off, disable Alan-OS Game Mode under KWin Scripts in System Settings.
- **Accent Color from Wallpaper** (the logo menu, off by default) recolours selections and buttons to match the main
  screen's wallpaper. The dock and System Display stay teal.
- **Quick Look**: press Space on a file in Dolphin to preview pictures, PDFs, text, video and sound. Space or Esc
  closes it. Selection mode, which used Space, is still in Dolphin's menu. PDFs need Qt PDF and video needs Qt Multimedia.
  The installer leaves Space alone if you've already changed either shortcut.

- **Stay Awake** (the logo menu, or Super+Ctrl+I) keeps the PC from sleeping or locking. It's the same switch as the
  one under Power in the tray, so either place turns it off.

Super+Ctrl shortcuts come with the optional Omarchy-style shortcuts.

## Undo

```sh
./install.sh --uninstall          # asks before restoring panels saved by --layout
./install.sh --restore-panels     # only restore panels, keep the theme installed
setup/uninstall.sh --dry-run      # show what it would do
```

It undoes the optional extras too (Omarchy keys, Mac-style keys, Crystal Dock autostart), removes the
Alan-OS themes and menu widget, and restores the settings Alan-OS changed. Bundled third-party widgets and
`~/.config/alanos` are kept.

The first confirmed `--layout` saves the original panels under
`${XDG_STATE_HOME:-$HOME/.local/state}/alanos/panels-original`. Later rebuilds keep this snapshot.
Panel restoration preserves desktop wallpaper and widgets, and saves the current panel configuration before restoring.

The lock screen is Plasma's own and picks up the Alan-OS colours automatically. The login screen depends on
your display manager; with SDDM, System Settings → Login Screen → "Apply Plasma Settings" copies the colours
and wallpaper over.

## Shortcuts

| Keys | Action |
|---|---|
| Super+Space | search (KRunner) |
| Super+Shift+3 / 4 / 5 | screenshot: screen / area / Spectacle |
| Super+Print | screenshot window |
| Super+Alt+Return / Super+Alt+keypad Enter | arrange the workspace or toggle Herdr |
| top-left corner | window overview |

**Arrange Workspace** puts browser windows on the left, Herdr and editors in the center, and chat
and documents on the right. You can also run it from the Alan-OS logo menu. When Herdr is already
on the center display, the same action maximizes and focuses it, or minimizes it if it's already
maximized and focused. When arranging windows, an open editor shares the center with Herdr and
gets 60% of the available width. Another open terminal can fill Herdr's slot if Herdr is closed
or minimized on another display. When a side display is unavailable, its windows share the center.
The shortcut arranges matching windows already open on the current desktop and activity.
Repeated windows in the same category share one slot. See KWin Scripts in System Settings to disable it.
To customize matching, set `BrowserApps`, `EditorApps`, `PreferredTerminalApps`, `TerminalApps`,
or `ChatAndDocsApps` under `[Script-alanos_workspace]` in `~/.config/kwinrc`. Use comma-separated
app IDs. A trailing `*` matches a prefix, as in `libreoffice*`.
Set `CenterOutput` to pin the center to a named output.
Reload the script after editing those settings.

## Notes

- Built from the installed Breeze theme, so `./install.sh` after a Plasma update picks up upstream fixes.
- Bundled widgets are third-party (GPL); see Credits.

## Dock with magnification (optional)

Plasma's own dock can't zoom icons on hover, so Alan-OS can use Crystal Dock instead,
styled to match (flat slate glass, teal dot for the active app, 48 → 84 px zoom):

On Arch-based systems, `./install.sh --dock` installs it from the AUR (`crystal-dock-git`, with paru or yay) and
sets it up. Elsewhere, install Crystal Dock for your distribution first, then run:

```sh
setup/crystal-dock.sh           # apply the config and start Crystal Dock in Plasma
setup/crystal-dock.sh --undo    # back to the Plasma dock
```

Colours come from `palette.env` and `palette-light.env`, and the dock follows when you switch between light and
dark (it restarts to do so). Zoom size: `maximumIconSize` in `setup/crystal-dock/appearance.conf`.
Pinned apps and screen: `launchers=` and `screen=` in `~/.config/crystal-dock/KDE/panel_1.conf` (the launchers
value must stay in quotes). The script only writes that file the first time, so your pins are kept.
The dock reloads its configured screen when the set of connected displays changes.

To reorder, add or remove pinned apps, choose **Edit Dock…** in the logo menu. Saving restarts the dock.

## Lock screen and login screen (optional login part)

`./install.sh` gives the lock screen the Alan-OS look: a large clock with the date at the top,
and a slate glass password field with a teal focus ring. Media controls also sit on glass. It is a restyled copy of
your installed Plasma lock screen, rebuilt each time you run `./install.sh`. If a Plasma update
changes the lock screen too much, the build keeps the stock one. Plasma also falls back to its
own lock screen if ours fails to load. Wayland sessions only. It takes effect at the next login.

The login screen is separate and needs sudo. `setup/login.sh` switches to KDE's Plasma Login Manager:

```sh
setup/login.sh --dry-run   # show what it would do
setup/login.sh             # install if needed, copy settings, switch at the next boot
setup/login.sh undo        # go back to the login screen you had before
```

It copies your Alan-OS colours, accent, fonts and cursor to the login screen and nothing else
from your settings. The login screen can't read your home folder, so fonts installed only for
you are copied to `/usr/local/share/fonts/alanos`, and the login screen uses Breeze icons. Its
layout is KDE's own; Plasma Login Manager doesn't support themes. It also installs a small helper,
`/usr/local/libexec/alanos-login-wallpaper`, and a polkit rule that lets only you run it, so the
login wallpaper can follow your wallpaper. The helper copies only PNG, JPEG or WebP files from
`~/Pictures/Wallpapers/spans/`. To keep it in step with `wallpaper-span`, add this after the
script changes the lock screen wallpaper (`$tile` is the new middle tile):

```sh
[ -x /usr/local/libexec/alanos-login-wallpaper ] && pkexec /usr/local/libexec/alanos-login-wallpaper "$tile"
```

If the login screen doesn't appear after a reboot, press Ctrl+Alt+F3, log in, run
`sudo systemctl enable --force cosmic-greeter.service` (or the display manager you had), and reboot.

## System Display (optional)

A live readout of the computer that fills one screen: CPU (every thread), GPU, memory, disks,
network, uptime and the busiest processes, in Alan-OS glass over the wallpaper. `./install.sh`
installs the widget. Put it on the right-most monitor (all monitors need to be on):

```
setup/sysdisplay.sh --dry-run   # show the Plasma script it would run
setup/sysdisplay.sh             # add it to the right-most monitor's desktop
setup/sysdisplay.sh undo        # take it off every desktop
```

Right-click it, then **Configure System Display → Style**, to pick one of four looks:
**Glass column** (one frosted column down the right side), **Instrument panel** (the whole screen
as glass tiles, with every temperature sensor along the bottom), **Floating type** (thin type and glowing graphs straight on the wallpaper)
or **Floating panel** (everything on the Instrument panel, without the glass).
Click the weather in any style for the next 24 hours and a 10 day forecast (hourly needs a BBC
station in the tray's weather widget; other stations show the days they have).
Click a drive to see its largest folders, and click a folder to go into it. Sizes are kept and measured
again in the background when they get old; the first look at a big hard drive takes a few minutes.
Click anything else (CPU, GPU, memory, network, top processes, temperatures) for its last 10 minutes,
hour or day, and for the apps using the most processor or memory. The history begins when the display starts.
Temperatures stay in a quiet grey until a part runs warm (amber) or hot (red). You get a notification when a part
stays too hot for a minute, or a drive is 95% full; turn that off with **Alerts** in the same settings.
If the dock is on another screen, turn off **Leave room for a dock** there to use the full height.
It follows light and dark mode and costs well under 1% of a CPU core.
NVMe drives report their temperature on their own; for SATA SSDs and hard drives, run
`setup/drive-temps.sh` once (it loads the kernel's `drivetemp` module, now and at boot).

For the CPU's power use, and a `CPU+GPU` total, run `setup/cpu-power.sh` once (`undo` reverses it).
The kernel keeps that reading for root; the script lets administrator accounts read it too. The total
is measured, and covers only those two parts: nothing reports what the rest of the PC draws.

While a game (a Steam game, windowed or not, or any full-screen window) is drawing, every style also shows its frame rate, with
nothing to set up in the game. KWin counts the frames that reach the screen, so the number tops
out at the monitor's refresh rate.

With no game running, the same spot shows a local AI model served by llama.cpp's `llama-server`
(alone or as a router of models, on port 8080 or 8081): its speed in tokens per second while it
writes (or its last run's speed while idle), what it's doing, and its name, quantization and
context in use. A model that is asleep or unloaded isn't shown. If you start `llama-server` with
`--sleep-idle-seconds`, add `--metrics` too: without it, the display has to check on the model in a
way that counts as use, and it never falls asleep.

| Glass column | Instrument panel |
|---|---|
| ![Glass column](docs/superpowers/notes/sysdisplay/col.jpg) | ![Instrument panel](docs/superpowers/notes/sysdisplay/panel.jpg) |
| **Floating type** | **Floating panel** |
| ![Floating type](docs/superpowers/notes/sysdisplay/float.jpg) | ![Floating panel](docs/superpowers/notes/sysdisplay/floatpanel.jpg) |

What a click opens (sample data):

| A drive | Temperatures |
|---|---|
| ![A drive's largest folders as bars](docs/superpowers/notes/sysdisplay/card-storage.webp) | ![Every temperature sensor with its history and peak](docs/superpowers/notes/sysdisplay/card-temps.webp) |
| **GPU** | **Memory** |
| ![GPU load, temperature and power over the last hour](docs/superpowers/notes/sysdisplay/card-gpu.webp) | ![The apps using the most memory](docs/superpowers/notes/sysdisplay/card-memory.webp) |

Wallpaper in these pictures: [Carina Nebula](https://esahubble.org/images/heic0707a/), NASA, ESA, N. Smith
(University of California, Berkeley), and The Hubble Heritage Team (STScI/AURA),
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), cropped.

## Omarchy-style shortcuts (optional)

```sh
setup/omarchy-keys.sh          # apply live, no logout needed (Super+/ shows the list)
setup/omarchy-keys.sh undo     # restore the shortcuts you had before
```

Adapted to KDE: Super+Enter terminal, Super+Ctrl+F fullscreen, Super+1–4 desktops,
Super+Alt+1–4 move window to desktop (Super+Shift+3/4 stay as screenshots), Super+arrows move focus,
Super+Alt+arrows tile, Super+Shift+←/→ move window to another screen, Super+Shift+letters launch apps,
Super+Ctrl+letters for system tools, Super+Shift+Space hides the menu bars, Super+Ctrl+I keeps the PC awake.
The full table is in `setup/omarchy-keys/keys.py`.

The launchers use the first installed app of each kind (terminal: Ghostty, kitty, Alacritty, WezTerm,
foot, Konsole; browser: Firefox, Brave, Chromium, Chrome, Vivaldi, Zen; files: Dolphin, Nautilus, …).
To choose your own apps or add launchers, create `~/.config/alanos/launchers.conf` and run the script again:

```ini
browser = brave --new-window                 # replace a built-in launcher's command
notes = Meta+Shift+N | Notes | obsidian      # add a launcher: key | name | command
emoji = none                                 # turn one off
```

## Mac-style Super shortcuts (optional)

```sh
setup/mac-keys.sh        # Super+C/V/X/A/Z/S/F/T/W/... act like Ctrl+ in apps (keyd)
setup/mac-keys.sh undo
```

keyd turns Super+<key> into Ctrl+<key> for apps. In terminals (Ghostty, kitty, Alacritty, Konsole, WezTerm,
foot) `app.conf` sends the terminal's own Ctrl+Shift shortcuts instead, so Super+C copies there and Ctrl+C
still interrupts. Add other terminals in `~/.config/alanos/keyd-app.local.conf` (same format; class names
are lower case with dots turned into dashes, `keyd-application-mapper -v` shows them). Log out and back in
once after the first run so you're in the `keyd` group. Window keys that clashed
moved to Super+Ctrl: fullscreen F, maximise M, keep-above O, overview S, clipboard history V; help is Super+/.
keyd works below the desktop, so the mapping also applies in any other desktop session you use (without the
terminal overrides).

## Credits

Bundled widgets, each under its own licence (see its `metadata.json`):

- [Window Title](https://github.com/dhruv8sh/plasma6-window-title-applet) by Dhruvesh Surolia (GPL-2.0), patched for Plasma 6.8
- Launchpad Plasma by Ademir (GPL-2.0+)
- [Flex Hub](https://github.com/zayronxio/Plasma.Flex.Hub/) and [Simple Separator](https://store.kde.org/p/2137418) by zayronxio (GPL-3.0+)

Inspired by macOS and [Omarchy](https://omarchy.org). Built from KDE's Breeze theme.

## Licence

GPL-3.0-or-later (see `LICENSE`).
