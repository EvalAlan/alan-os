# System display weather: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show current weather and a 3-day outlook in all three System Display styles, from the tray weather widget's station.

**Architecture:** `Weather.js` (pure parsing) turns the weather engine's data map into one plain object. `SystemData.weather` holds that object, fed by a plasma5support DataSource whose source comes from the tray widget's config. Each style reads `sys.weather`.

**Tech Stack:** QML/JS, `org.kde.plasma.plasma5support` (weather engine), offscreen `qml6` tests.

**Spec:** `docs/superpowers/specs/2026-12-20-sysdisplay-weather-design.md`

## Global Constraints

- Temperatures are shown in °F and wind in mph. With no data, show "—" or hide the block; never show "NaN" or "undefined".
- No new settings. The location and provider come from the tray weather widget.

## Review Focus

- No tray weather widget configured: SystemData has `weather === null`, and every style hides its weather with no errors. Tested in Task 2.
- The feed reports °F or m/s instead of °C/mph: converted correctly. Tested in Task 1.
- "Tonight" forecast with an empty high: today's high falls back to day 1. Tested in Task 1.
- A negative temperature (−4 °F) shows "-4°F". Tested in Task 1.
- The panel header must still fit during a game, with a long game name gone from the header (already done). Visual check in Task 3.

---

### Task 1: `Weather.js`

**Files:** Create `widgets/org.alanos.sysdisplay/contents/ui/Weather.js`, `tests/qml/tst_weather.qml`

**Interfaces:** Produces `Weather.parse(data) -> { temp, condition, icon, high, low, wind, days: [{ day, icon, high, low }] } | null` (temps in °F as numbers or NaN; `wind` a string such as "13 mph SSW" or ""). Also `Weather.sourceFrom(appletsrcText) -> string` (`"provider|weather|placeInfo"`, or "" when there is no station).

- [ ] **Step 1: Write the tests** against the sample captured on Venus (BBC, Temperature=0 unit 6001, Wind Speed=13 unit 9002 SSW, days 0–6). Assert:
  - `temp === 32`, `condition === "thick cloud"`, `icon === "weather-overcast"` (fallback from day 0)
  - `high === 43` (day 1 high 6 °C), `low === 36` (day 0 low 2 °C; spec: low from day 0)
  - `wind === "13 mph SSW"`
  - `days.map(d => d.day)` is `["Sun","Mon","Tue"]`, and `days[2].high === 46`
  - Fahrenheit input (unit 6002, Temperature=-4) gives `temp === -4`; km/h input (9001, 20) gives "12 mph"
  - `parse({})` is `null`
  - `sourceFrom` returns `"bbcukmet|weather|North Tonawanda, United States, US|5129245"` from a two-line `[WeatherStation]` sample, and `""` from text without one
- [ ] **Step 2: Run** `bash tests/test_sysdisplay_qml.sh`. Expected: tst_weather fails (file missing).
- [ ] **Step 3: Implement** `Weather.js` (`.pragma library`).
- [ ] **Step 4: Run.** Expected: all pass.
- [ ] **Step 5: Commit** "System display: weather parsing".

### Task 2: SystemData weather and the three styles

**Files:** Modify `SystemData.qml`, `InstrumentPanel.qml`, `GlassColumn.qml`, `FloatingType.qml`, `tests/qml/MockData.qml`, `tests/qml/tst_styles_game.qml`

**Interfaces:** Consumes `Weather.parse` and `Weather.sourceFrom`. Produces `SystemData.weather` (object or null).

- [ ] **Step 1: Tests.** Add `weather` to MockData (the mockup values: 32, "thick cloud", 43/36, "8 mph SSW", Sun/Mon/Tue). In tst_styles_game, for each style: with weather, the visible text includes "32" and "°F". With `data.weather = null`, no text includes "°F". The panel header text no longer includes "procs".
- [ ] **Step 2: Run.** Expected: the new checks fail.
- [ ] **Step 3: SystemData.** Read the appletsrc once at start (the existing executable command pattern: `cat` the file), set `weatherSource` from `Weather.sourceFrom`, and add a `P5.DataSource { engine: "weather"; interval: 1800000; connectedSources: weatherSource ? [weatherSource] : [] }` whose `onNewData` sets `weather = Weather.parse(data)`.
- [ ] **Step 4: Styles,** as in the spec's Design section (the mockup layouts).
- [ ] **Step 5: Run.** Expected: all pass. Then live-check with `tst_systemdata.qml`: add `ok("weather from the tray's station", d.weather === null || isFinite(d.weather.temp))`.
- [ ] **Step 6: Commit** "System display: weather in every style".

### Task 3: Verify on Venus, screenshots, PR

- [ ] **Step 1:** Render all styles idle and in game mode (headless KWin with a throwaway `XDG_CONFIG_HOME`). Expected: nothing overflows, the panel header fits while gaming, and the column keeps 5 process rows.
- [ ] **Step 2:** Install on Venus, restart plasmashell, and check the journal for no `sysdisplay` errors. Screenshot to check that the weather shows.
- [ ] **Step 3:** Re-render the README screenshots (with a game, as now). Commit, push the branch, and open a PR.
