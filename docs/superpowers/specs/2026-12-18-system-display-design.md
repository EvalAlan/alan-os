# Alan-OS system display: design

Date: 2026-12-18. Status: approved by Alan, 2026-12-18.

## Intent

Alan wants a full live readout of Venus's hardware on the right monitor, in the spirit of conky. It should look "super pretty" and match Alan-OS. He saw three mockups (Glass column, Instrument panel, Floating type), liked all three, and wants to choose between them. Mockups: `.superpowers/brainstorm/20004-1797580849/content/directions.html` (generator in the session scratchpad; regenerate from the descriptions below if gone).

What it's for (Claude's reading, not contradicted): glancing at what the machine is doing while gaming or working on the other two screens, without opening a monitor app.

## Goals

- One Plasma desktop widget, `org.alanos.sysdisplay` ("System Display"), on the right monitor's desktop.
- Three styles with the same data, chosen in right-click → Configure → Style; switching is instant, no restart:
  - **Glass column**: one slate-glass column down the right side (about 22% of the screen width, full height between the top bar and the dock area); wallpaper visible to its left. Clock and uptime at top, three ring gauges (CPU, GPU, RAM), then CPU (per-thread bars + history graph), GPU (history, VRAM, fan, junction), memory bar, disk bars, network graph (down filled, up as a line), top processes.
  - **Instrument panel**: the whole screen becomes a grid of glass tiles: header strip (clock, host, OS/kernel, uptime, load, a "temps normal" status), tall CPU and GPU tiles (ring, big temperature, details, history graph), and tiles for memory, network, storage and top processes.
  - **Floating type**: no panels. Very large thin clock, then CPU/GPU/RAM/NET lines in thin type with glowing history graphs, and disk usage as thin bars, all drawn straight on the wallpaper with soft shadows for legibility.
- Data shown (all available on Venus through Plasma's stats service `ksystemstats`, verified 2026-12-18 with `kstatsviewer`):
  - CPU: total load, each of the 16 threads, clock, Tctl temperature.
  - GPU (RX 9070 XT, `gpu/gpu0/*`): usage, core clock, edge/junction/memory temperature, fan, power, VRAM used/total.
  - Memory: used/total, zram swap use.
  - Disks: used/total for the NVMe 9100 PRO, 850 EVO and WD 10 TB; read/write rates.
  - Network: down/up rate of the wired interface.
  - System: hostname, OS, kernel, Plasma version, uptime, load average, clock.
  - Top 5 processes by CPU, with CPU % and memory.
- Values refresh about once a second; graphs keep about the last 60–90 seconds.
- Colours follow the Alan-OS palette (`palette.env`: slate glass, teal `ACCENT_COLOR`), with CPU teal, GPU violet, RAM blue. Temperatures and fills turn amber, then red, as they climb (thresholds in "Left to the builder").
- Glass styles blur the wallpaper behind the glass (frosted look, like the mockups).
- Installed by `./install.sh` like the other Alan-OS widgets; placed on the right monitor by an optional setup script; removed by `setup/uninstall.sh`.

## Non-goals

- No alerts, notifications or logging of history to disk.
- No clicking through to app actions (no kill-process button). Configure is the only interaction.
- No settings beyond the style in the first version (no per-section toggles, no custom colours outside the palette).
- Not for other monitors or other machines' layouts in this version, beyond working sensibly if the right monitor isn't there.

## Anti-goals (failure even if it "works")

- It looks like a stock Plasma system monitor or a plain table: it must match the mockups' polish.
- It visibly loads the machine or causes stutter in games (it must stay a light consumer of already-collected stats).
- It covers or steals clicks from windows on that screen, or sits above them.
- Wrong or stale numbers shown as if live (missing sensors must show "—", not 0).

## Constraints and findings

- Plasma 6.8 on Wayland. The right monitor is HDMI-A-1, logical geometry 1920×1080 at x=3840 (DP-1 left, DP-2 middle).
- `ksystemstats` is running; QML modules `org.kde.ksysguard.sensors`, `.formatter`, `.process` and `.faces` are installed.
- Existing widget pattern: `widgets/<id>/metadata.json` + `contents/ui/*.qml`; `install.sh` copies every folder in `widgets/` to `~/.local/share/plasma/plasmoids/`. Desktop/panel changes go through `plasmashell` `evaluateScript` (see `setup/crystal-dock.sh`, `setup/uninstall.sh`).
- Optional features follow the `setup/<name>.sh` pattern with an undo and a dry run (see `setup/login.sh`).
- The wallpaper rotates every 30 minutes across three screens (`wallpaper-span`); the blur must follow the current wallpaper.
- Alan-OS has a light variant (`palette-light.env`).

## Approaches considered

1. **Plasma desktop widget (chosen by Alan).** Native QML, real wallpaper blur, reads `ksystemstats` (no extra load), palette-driven, installed like the Stay Awake widget. Trade-off: rebuilt in QML, so very close to the mockups rather than pixel-identical.
2. Real conky with three configs and a switch script. Rejected: no wallpaper blur on Wayland so the glass styles look flat; staying on the right screen behind windows is unreliable; duplicate sensor reading.
3. The HTML mockups in a borderless window behind everything. Rejected: needs a stats service and a browser engine running all day, and the blur would be faked from a wallpaper copy that drifts when the wallpaper rotates.

## Design

### Widget `widgets/org.alanos.sysdisplay`

- A Plasma/Applet package with one main QML file that loads one of three style components (`GlassColumn.qml`, `InstrumentPanel.qml`, `FloatingType.qml`), plus shared pieces: a data model (all sensors, history buffers, process list), a ring gauge, a history graph, a bar, per-thread bars, and the glass card.
- Config: one key, `style` (`column` | `panel` | `floating`, default `column`), with a config page (a simple list or combo box with a short description of each).
- The widget covers the whole right screen (it is placed full-screen by the setup script). Each style lays itself out inside that area; areas a style doesn't use are transparent. Switching style only swaps the component; geometry stays.
- Data model: one `Sensors.SensorDataModel`/`Sensor` set shared by all styles, so switching style doesn't restart history. Missing sensors show "—".
- Process list: the ksysguard process model, sorted by CPU, top 5, refreshed every 2 s.
- Colours: generated from both palettes at build time (`palette.env` and `palette-light.env`), so a palette change plus `./install.sh` restyles it. The widget follows Plasma's light/dark switch while running: it picks the light or dark set from the current colour scheme's background lightness. Floating type keeps light text with shadows in both (it sits on the wallpaper, not on a theme surface). *(Claude's call: Plasma switches Alan-OS Light/Dark on its own, so an install-time choice would go stale.)*
- Blur: glass cards blur the wallpaper that is behind them. Proposed mechanism: take the desktop containment's wallpaper item as a texture source for each card's region and blur it with `MultiEffect`. The blurred image is made once per wallpaper change (a static texture), not re-blurred on each data update. This needs a spike first (see Open risks).
- Cost budget *(Claude's call)*: plasmashell's extra CPU averages under 1% of one core with the display running, measured over a minute with `pidstat`; no continuous GPU work beyond redrawing the changed numbers and graphs once a second. The process list (which reads `/proc` itself, unlike the other stats) refreshes every 2 s and is the first thing to slow down if the budget is missed.
- Fonts: the Alan-OS UI font for text, a monospace font for numbers so digits don't jitter.

### Placement: `setup/sysdisplay.sh`

- `setup/sysdisplay.sh` adds the widget to the desktop of the right-most screen (by geometry), sized to fill it, with the default style. `--dry-run` shows what it would do; `undo` removes it.
- It only adds it once (re-running doesn't duplicate). If there is only one screen, it says so and does nothing.
- `install.sh` installs the widget package and prints a one-line hint about `setup/sysdisplay.sh` (as it does for `setup/login.sh`). `setup/uninstall.sh` removes the widget from desktops and deletes the package.

### Verification

- Tests (repo style: shell tests with stubs, Python unittest) for the setup script's add/undo/dry-run and the palette generation.
- Load-test the QML with `qmllint` and in `plasmawindowed` for each style.
- On Venus: place it, check each style against the mockups, check the numbers against `kstatsviewer`, watch a wallpaper rotation, and check plasmashell's CPU against the cost budget above.

## Left to the builder

- Exact sizes, spacing and type scale for each style, matching the mockups; how many graph points; colour thresholds (proposal: amber from 75 °C, red from 90 °C for CPU/GPU; amber from 85 % for disks and memory).
- Which network interface: the busiest non-loopback one, or `network/all`.
- How "top processes" handles kernel threads and its own plasmashell (show as is).
- Animation polish (smooth needle/arc transitions, graphs easing), as long as it stays cheap.

## Open risks

1. **Wallpaper blur inside a desktop widget.** Getting the wallpaper item from the containment as a texture may not be possible from an applet. Fallback: load the current wallpaper image for that screen (from the containment's config) and blur the matching crop, updating when the wallpaper changes. Task 1 is a spike to prove one of these. **Alan decided (2026-12-18): the spike is a hard gate.** If neither way gives a clean blur within the cost budget, stop and go back to Alan before building anything that depends on the glass look (no tint-only or Floating-only fallback without asking).
2. **A full-screen desktop widget and desktop right-click.** Right-click on that screen will open the widget's menu (which includes Configure) rather than the desktop menu. Acceptable; the desktop menu remains on the other screens.
3. **Desktop edit mode / screen changes.** If monitors are reordered, the widget stays on the containment it was added to; re-running the setup script fixes placement.
