# System Display Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Plasma desktop widget `org.alanos.sysdisplay` that fills the right monitor with a live, Alan-OS-styled system readout in one of three styles (Glass column, Instrument panel, Floating type).

**Architecture:** One Plasma/Applet package in `widgets/org.alanos.sysdisplay`. A shared non-visual `SystemData.qml` owns every sensor, the history buffers and the process list; small visual components (ring, graph, bars, glass card) are reused by three style files that the main QML swaps by the `style` config key. Colours come from a `Palette.qml` generated from `palette.env`/`palette-light.env`. A setup script places it full-screen on the right-most screen through plasmashell scripting.

**Tech Stack:** QML (Qt 6, Plasma 6.8), `org.kde.ksysguard.sensors`, `org.kde.ksysguard.process`, `org.kde.kitemmodels`, `org.kde.plasma.plasma5support` (one small exec source), `QtQuick.Effects`; Python 3 (generator, unittest); bash (setup script, stubbed shell tests).

**Spec:** `docs/superpowers/specs/2026-12-18-system-display-design.md`

## Global Constraints

- Plasma 6.8, Wayland. Widget id `org.alanos.sysdisplay`, name "System Display", folder `widgets/org.alanos.sysdisplay`.
- Config key `style`: `column` | `panel` | `floating`, default `column`. Switching is instant, no restart, history kept.
- Refresh about once a second; graphs hold 90 samples. Process list: top 5 by CPU, every 2 s.
- Missing or unavailable values show "—", never 0.
- Colours: CPU teal (`ACCENT_COLOR`), GPU violet `#a78bfa`, RAM blue `#60a5fa`; temperatures amber from 75 °C, red from 90 °C; disk/memory fills amber from 85 %.
- Cost budget: plasmashell's extra CPU averages under 1% of one core over a minute (`pidstat`). Blur is not recomputed on data updates.
- Light/dark follows Plasma's colour scheme at runtime; Floating type keeps light text with shadow in both.
- Blur gate passed (spike 2026-12-18, see Task 1 notes): the desktop `ContainmentItem` (three parents above the applet) has property `wallpaper` (a `WallpaperItem`); a `ShaderEffectSource` on it with `sourceRect` = the card's rect mapped into it, blurred by `MultiEffect` (`blurMax: 64`), gives correct frosted glass at the 2× scale.
- Sensor ids (verified with `kstatsviewer`): `cpu/all/usage`, `cpu/cpuN/usage` (N 0–15, count from `cpu/all/cpuCount`), `cpu/all/averageFrequency`; `gpu/gpu0/{usage,temperature,temp2,temp3,fan1,power,usedVram,totalVram,coreFrequency}`; `memory/physical/{used,total}`, `memory/swap/{used,total}`; `network/all/{download,upload}`; `os/system/{hostname,prettyName,uptime}`, `os/kernel/version`, `os/plasma/plasmaVersion`; disks: `disk/<id>/{used,total,usedPercent,read,write}` for each mounted filesystem id (not raw `sdX`/`nvmeXnY`, not `all`).
- CPU temperature: ksystemstats reports 0 on this CPU. Read Tctl from the hwmon whose `name` is `k10temp`, `temp1_input` (millidegrees), every 2 s via a Plasma5Support `executable` source running one `sh -c` command; "—" if not found.

## Review Focus

1. A sensor that doesn't exist on another machine (no GPU, no k10temp, different disk ids) → that field shows "—" and the rest still works. Pinned in Task 3 (`qmltestrunner`-free check: load in `plasmawindowed` with a bogus id, see "—").
2. The wallpaper rotates (every 30 min) → glass blur shows the new wallpaper. Pinned in Task 6 (run `wallpaper-span next`, screenshot).
3. Only one screen, or setup run twice → no widget added / no duplicate. Pinned in Task 5 tests.
4. Plasma switches to Alan-OS Light → glass uses the light set. Pinned in Task 6 (switch scheme, screenshot, switch back).
5. Undo after the widget was moved or the right screen was unplugged → undo removes every instance on every desktop. Pinned in Task 5 tests.

---

### Task 1: Record the blur finding

**Files:**
- Create: `docs/superpowers/notes/2026-12-18-sysdisplay-blur.md`

- [ ] **Step 1:** Write what the spike proved (the parent chain `BasicAppletContainer → AppletsLayout → FolderViewDropArea → ContainmentItem`, property `wallpaper`, not `wallpaperItem`/`wallpaperGraphicsObject`; the property is null for the first moments, so search on a repeating timer until found; plasmashell caches QML, so reload by restarting it, and systemd stops restarts after ~5 in a row: `systemctl --user reset-failed plasma-plasmashell` recovers).
- [ ] **Step 2:** Commit `git commit -m "Notes: how the system display blurs the wallpaper" -- docs/superpowers/notes/2026-12-18-sysdisplay-blur.md`

### Task 2: Palette generator

**Files:**
- Create: `src/sysdisplay.py`, `tests/test_sysdisplay.py`
- Create (generated, committed as the default): `widgets/org.alanos.sysdisplay/contents/ui/Palette.qml`
- Modify: `build.sh`, `install.sh`

**Interfaces:**
- Produces: `render_palette(dark: dict, light: dict) -> str` (QML text) and CLI `python3 -I src/sysdisplay.py DARK_ENV LIGHT_ENV OUT_QML`. `Palette.qml` is a `QtObject` with property `bool light` (set by the widget) and colour properties `glassTop`, `glassBottom`, `edge`, `text`, `subtext`, `accent`, `accentSoft`, `gpu`, `ram`, `warn` (`#f5b544`), `hot` (`#f87171`), `track`, each choosing the light or dark value by `light`.
- `parse_env(path) -> dict` reads `KEY=value` lines, ignoring comments.

- [ ] **Step 1: Failing tests** `test_render_uses_both_palettes` (dark `BAR_COLOR` and light `BAR_COLOR` both appear in output; `accent` uses `ACCENT_COLOR`), `test_parse_env_strips_comments` (`ACCENT_COLOR=#1fc9b3   # teal` → `#1fc9b3`), `test_output_is_qml_qtobject` (starts with `import QtQuick` and contains `QtObject {`).
- [ ] **Step 2:** Run `python3 -I -m unittest discover -s tests -p 'test_sysdisplay.py'` → FAIL (module missing).
- [ ] **Step 3:** Implement. glassTop = `BAR_COLOR` at 60% alpha, glassBottom = `VIEW_COLOR` at 70% alpha, edge = white 12% (dark) / black 10% (light), text = `LOCK_TEXT_COLOR` (dark) / `#0f172a` (light).
- [ ] **Step 4:** Run tests → PASS. Generate the committed default: `python3 -I src/sysdisplay.py palette.env palette-light.env widgets/org.alanos.sysdisplay/contents/ui/Palette.qml`.
- [ ] **Step 5:** `build.sh`: after the variants, generate `build/sysdisplay/Palette.qml`. `install.sh`: after copying widgets, copy it over the installed widget's `Palette.qml`.
- [ ] **Step 6:** Commit.

### Task 3: Widget core: data, components, config

**Files (all under `widgets/org.alanos.sysdisplay/`):**
- Create: `metadata.json` (Category "System Information", `X-Plasma-API-Minimum-Version` "6.0", no NotificationArea keys), `contents/config/main.xml` (`style`, String, default `column`), `contents/config/config.qml` (one "Style" page), `contents/ui/ConfigStyle.qml` (three radio buttons with a one-line description each, `cfg_style`), `contents/ui/main.qml`, `contents/ui/SystemData.qml`, `contents/ui/Ring.qml`, `contents/ui/HistoryGraph.qml`, `contents/ui/Meter.qml`, `contents/ui/CoreBars.qml`, `contents/ui/Glass.qml`, `contents/ui/ProcessList.qml`, `contents/ui/Fmt.js`

**Interfaces:**
- `SystemData` (QtObject, one instance in `main.qml`, passed to styles as `data`): properties `cpuUsage`, `cpuFreqGHz`, `cpuTemp`, `cores` (array of 16 numbers), `gpuUsage`, `gpuTemp`, `gpuJunction`, `gpuMemTemp`, `gpuFan`, `gpuPower`, `vramUsed`, `vramTotal`, `memUsed`, `memTotal`, `swapUsed`, `swapTotal`, `netDown`, `netUp`, `hostname`, `osName`, `kernel`, `plasmaVersion`, `uptime`, `disks` (array of `{name, used, total, percent}`), and history arrays `cpuHistory`, `gpuHistory`, `memHistory`, `downHistory`, `upHistory` (90 samples, newest last). Unknown values are `NaN`.
- `Fmt.js`: `pct(v)`, `temp(v)`, `bytes(v)`, `rate(v)`, `duration(s)`; each returns `"—"` for `NaN`/undefined.
- `Ring { value; color; color2; big; small; thickness }`, `HistoryGraph { values; color; filled; lineWidth }` (Canvas, repaint only on `valuesChanged`), `Meter { value; color }`, `CoreBars { values }`, `ProcessList { rows: 5 }` (process model + `KSortFilterProxyModel` sorted by CPU), `Glass { radius; light }` (finds the wallpaper as in Global Constraints; blurred `ShaderEffectSource` + tint gradient + 1 px edge; falls back to tint alone until found).
- `main.qml`: `PlasmoidItem`, `NoBackground`, full representation is a `Loader` whose `source` is `GlassColumn.qml` / `InstrumentPanel.qml` / `FloatingType.qml` by `Plasmoid.configuration.style`; sets `Palette.light` from `Kirigami.Theme.backgroundColor` lightness > 0.5.

- [ ] **Step 1:** Write the files; `main.qml` temporarily loads a debug style listing every `SystemData` value as text.
- [ ] **Step 2:** `qmllint` each file (no errors other than unresolved Plasma imports) and run `plasmawindowed org.alanos.sysdisplay` after copying to `~/.local/share/plasma/plasmoids/`; compare five values with `kstatsviewer` (within one refresh). Expected: all numbers present, CPU temp from k10temp, an invented sensor id shows "—".
- [ ] **Step 3:** Commit.

### Task 4: The three styles

**Files:** Create `contents/ui/GlassColumn.qml`, `contents/ui/InstrumentPanel.qml`, `contents/ui/FloatingType.qml`.

- [ ] **Step 1:** Build each to match the mockups (`.superpowers/brainstorm/20004-1797580849/content/directions.html`) as described in the spec's Goals, sizing from the widget's width (the mockups use 1 unit = 1% of screen width). Top inset leaves room for the top bar (about 3% width), bottom inset for the dock (about 6%).
- [ ] **Step 2:** For each style, set it in config, view in `plasmawindowed` at 1920×1080, screenshot, and compare to the mockup. Fix anything that is clearly off.
- [ ] **Step 3:** Commit.

### Task 5: Placement script

**Files:** Create `setup/sysdisplay.sh`, `tests/test_sysdisplay.sh`. Modify `install.sh` (hint line), `setup/uninstall.sh` (remove widget + package).

**Interfaces:**
- `setup/sysdisplay.sh [--dry-run|-n] [undo]`. Uses `alanos_qdbus ... evaluateScript`. Add: find the desktop whose `screenGeometry(d.screen).x` is largest; if fewer than 2 desktops, print "Only one screen: nothing to do." and exit 0; if any desktop already has `org.alanos.sysdisplay`, print "Already on the right monitor." and exit 0; else `addWidget("org.alanos.sysdisplay", 0, 0, g.width, g.height)`. Undo: remove it from every desktop.
- Tests stub `qt-dbus` (via `ALANOS_SETUP` override or PATH, matching how `setup/lib.sh` resolves it) to record the script and return canned output.

- [ ] **Step 1: Failing tests** `test_dry_run_sends_nothing`, `test_add_script_targets_rightmost_and_full_size` (script text contains `addWidget("org.alanos.sysdisplay"` and the width/height from `screenGeometry`), `test_undo_removes_from_all_desktops` (script iterates `desktops()` and calls `remove()`), `test_one_screen_message` (stub returns the one-screen message; exit 0).
- [ ] **Step 2:** Run `bash tests/test_sysdisplay.sh` → FAIL.
- [ ] **Step 3:** Implement; the duplicate and one-screen checks live in the JS so they use the live layout.
- [ ] **Step 4:** Run → PASS; run all tests.
- [ ] **Step 5:** Commit.

### Task 6: On Venus

- [ ] **Step 1:** `./install.sh` (non-layout run), then `setup/sysdisplay.sh`. Screenshot the right monitor (`spectacle -b -n -f`, crop the right third).
- [ ] **Step 2:** Each style via config: screenshot, compare with mockups.
- [ ] **Step 3:** `wallpaper-span next` → glass shows the new wallpaper. Switch to Alan-OS Light and back → glass follows.
- [ ] **Step 4:** `pidstat -p $(pgrep -x plasmashell) 5 12` with the widget vs. without (undo, re-add) → difference under 1% average.
- [ ] **Step 5:** Run all tests; commit any fixes; update README (one paragraph under the optional features) and the vault.
