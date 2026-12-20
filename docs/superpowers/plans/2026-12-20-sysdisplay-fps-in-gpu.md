# Game frame rate inside the GPU box: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** While a game runs, each System Display style shows the frame rate inside its GPU block instead of in a separate header or section.

**Architecture:** This changes only the three style files (`InstrumentPanel.qml`, `GlassColumn.qml`, `FloatingType.qml`) and adds one helper to `Fmt.js`. A shared mock of `SystemData` in `tests/qml/` lets a QML test load each style with and without a game.

**Tech Stack:** QML (Qt 6.12, Plasma 6.8), offscreen `qml6` tests run by `tests/test_sysdisplay_qml.sh`.

**Spec:** `docs/superpowers/specs/2026-12-20-sysdisplay-fps-in-gpu-design.md`

## Global Constraints

- With no game running (`sys.gaming` false), every style looks exactly as it does on `sysdisplay-polish` today.
- FPS text and the FPS line use `pal.accent`. GPU load stays `pal.gpu`.
- "low N" is the minimum of `sys.fpsHistory` (no percentile).
- Work lands on branch `sysdisplay-polish` (PR #12).

## Review Focus

- A game starts or stops while a style is shown: the GPU block switches between both layouts with no leftover FPS text. The tests below check both states for each style.
- A game is detected but `gameFps` is NaN (the first second): it shows "— fps", not "0 fps" or "NaN". This is pinned in Task 1.
- `fpsHistory` is empty while gaming: "low —" and no graph line. This is pinned in Task 1 (`Fmt.lowest([])`).
- A long game name ("Warhammer 40,000: Space Marine 2 — Ultra"): it elides within the GPU tile and doesn't widen the tile. This is a visual check in Task 3.
- The Glass column GPU header has to fit "118 fps · 291 W · 71°" in a 22%-wide card. This is a visual check in Task 3.

---

### Task 1: `Fmt.lowest` and a test that loads every style with and without a game

**Files:**
- Modify: `widgets/org.alanos.sysdisplay/contents/ui/Fmt.js`
- Create: `tests/qml/MockData.qml` (from the preview mock in the session scratchpad: every `SystemData` property a style reads, plus `gaming`, `gameName`, `gameFps`, `gameFrametime` and `fpsHistory`)
- Create: `tests/qml/tst_styles_game.qml`
- Modify: `tests/qml/tst_fmt.qml`

**Interfaces:**
- Produces: `Fmt.lowest(list) -> number` (the minimum of the known values above 0, NaN if none). `MockData { gaming: bool; gameFps: real }`.

- [ ] **Step 1: Write the failing tests.** In `tst_fmt.qml`: `eq("lowest", Fmt.lowest([120, NaN, 0, 86, 118]), 86)` and `ok("lowest of nothing", isNaN(Fmt.lowest([])))`. In `tst_styles_game.qml`, for each of the three style files, load it with `MockData` and collect every visible `Text.text` under the style. With `gaming: true` and `gameFps: 118`: `ok(style + " shows fps", texts.some(t => /118/.test(t) && /fps/.test(t)))`. For the panel, also check that no text under the header tile (the first `Glass`) contains "fps". With `gaming: false`: `ok(style + " no fps", !texts.some(t => /fps/i.test(t)))`. With `gaming: true` and `gameFps: NaN`: `ok(style + " unknown fps", texts.some(t => /—/.test(t) && /fps/.test(t)) && !texts.some(t => /NaN/.test(t)))`.
- [ ] **Step 2: Run** `bash tests/test_sysdisplay_qml.sh`. Expected: the new checks FAIL ("lowest" isn't defined; the panel header holds the fps; the column and floating styles show "118" in their own sections, so the fps text test may pass there, but the panel header check fails).
- [ ] **Step 3: Implement `Fmt.lowest(list)`** in `Fmt.js`.
- [ ] **Step 4: Run** the suite. Expected: the Fmt checks pass, and the style checks still fail until Tasks 2 and 3.
- [ ] **Step 5: Commit** "System display: Fmt.lowest and a game/no-game test for every style".

### Task 2: Instrument panel

**Files:** Modify `widgets/org.alanos.sysdisplay/contents/ui/InstrumentPanel.qml`

**Interfaces:**
- Consumes: `Fmt.lowest`. Existing components `Ring`, `Big` (with `subColor`), `Caption`, `Value`, `HistoryGraph`, `Trend`, `Pair`.

- [ ] **Step 1: Header.** Remove the gaming divider, the FPS column, the game name column and the FPS `HistoryGraph`, and make `procs` and `threads` always visible.
- [ ] **Step 2: GPU tile.** Ring size `(s.sys.gaming ? 6 : 7) * s.u`. The row spacing is `0.8 * s.u` while gaming. The temperature sub is `"jct " + temp` while gaming and `"edge · jct " + temp` otherwise. While gaming, add: a 1px `pal.track` divider (`4u` high, `0.2u` side margins); `Big { value: Fmt.num(gameFps); unit: "fps"; sub: Fmt.num(gameFrametime, 1) + " ms"; valueColor: pal.accent }`; and below the row, `Caption { text: gameName; color: pal.text; elide: Text.ElideRight; Layout.fillWidth: true }`.
- [ ] **Step 3: GPU trend.** While not gaming, keep `Trend { title: "load · last 90 s" }`. While gaming, use a header row with "● load" (`pal.gpu`) and "● fps" (`pal.accent`) on the left and `"low " + Fmt.num(Fmt.lowest(fpsHistory))` on the right. Below it, an `Item` holding the load `HistoryGraph` (gpu, filled, `gridLines: 3`, `dot: false`) and the FPS `HistoryGraph` (`maxValue: 0`, unfilled, accent, `lineWidth: 2`).
- [ ] **Step 4: Run** `bash tests/test_sysdisplay_qml.sh`. Expected: the panel checks pass.
- [ ] **Step 5: Commit** "System display: frame rate in the Instrument panel's GPU tile".

### Task 3: Glass column and Floating type, then verify on Venus

**Files:** Modify `GlassColumn.qml`, `FloatingType.qml` (in `widgets/org.alanos.sysdisplay/contents/ui/`), `docs/superpowers/notes/sysdisplay/*.jpg`

- [ ] **Step 1: Glass column.** Delete the gaming `Section`. Set the GPU `Section.detail` to `(s.sys.gaming ? "<font color='" + pal.accent + "'>" + Fmt.num(gameFps) + " fps</font> · " : "") + Fmt.num(gpuPower, 0) + " W · "`. Wrap the GPU `HistoryGraph` in an `Item` with an FPS overlay `HistoryGraph` (`visible: s.sys.gaming`, `maxValue: 0`, unfilled, accent).
- [ ] **Step 2: Floating type.** Delete the FPS `Line`. The GPU `Line.sub` gets the prefix `Fmt.num(gameFps) + " fps · "` while gaming. Set `history2: s.sys.gaming ? s.sys.fpsHistory : []` and `color2: s.pal.accent`. Give `Line` a `peak2` property (default `-1`, meaning use `peak`) so the FPS line keeps its own scale, with `maxValue: 0` when `peak2 === 0`. Pass `peak2: 0` for the GPU line.
- [ ] **Step 3: Run** the suite. Expected: all checks pass, 0 failed.
- [ ] **Step 4: Visual check.** Render all three styles in game mode and idle with the preview harness (headless `kwin_wayland --virtual`), including a 40-character game name. Expected: nothing is cut off or overlapping, and the idle renders match the current ones.
- [ ] **Step 5: Install on Venus** (rsync the widget, keeping the installed `SysPalette.qml`, clear the qmlcache, restart plasmashell). Check the journal for no `sysdisplay` errors. Re-render the README screenshots.
- [ ] **Step 6: Commit** "System display: frame rate in the GPU block of the column and floating styles", then push `sysdisplay-polish` and add a PR #12 comment summarising the change.
