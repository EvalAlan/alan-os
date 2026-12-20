# System display: weather

Date: 2026-12-20. Status: approved by Alan, 2026-12-20, after rendered mockups of all three styles.

## Intent

Alan wants the current weather on the System Display, for a glance before heading out. In the Instrument panel it goes where the frame rate used to sit; in the other two styles, wherever it looks best.

## Approaches considered

- **Plasma's weather engine with the tray weather widget's station (chosen).** No new service, no key, and the same location and provider as the tray (North Tonawanda, BBC). Changing the tray changes the display.
- A direct web API (such as Open-Meteo). This would need its own location setting and network code. Rejected.
- Its own location setting in Configure. Rejected: it duplicates the tray widget and breaks the "style is the only setting" rule.

## Design

- **Data:** `plasma5support` DataSource on engine `weather`, source `<provider>|weather|<placeInfo>`. `provider` and `placeInfo` are read from the first `[WeatherStation]` group in `~/.config/plasma-org.kde.plasma.desktop-appletsrc`. It refreshes every 30 minutes. With no station configured, nothing is shown.
- **Parsing (pure JS, tested):**
  - Temperature is in the feed's unit (6001 °C, 6002 °F) and is shown in **°F**, rounded.
  - Wind is in the feed's unit (9000 m/s, 9001 km/h, 9002 mph) and is shown in mph, with its direction.
  - Condition and icon come from "Current Conditions" and "Condition Icon". When those are missing or "weather-none-available", they fall back to forecast day 0's summary and icon.
  - Forecast rows read `day|icon|summary|high|low|precip`.
  - Today's high is the first non-empty high among days 0–1, and today's low is day 0's.
  - The chips show the next 3 days (days 1–3).
  - Anything unknown shows "—".
- **Instrument panel header:** after the host block: a divider, the icon (2.4u), the temperature (2.4u ExtraLight) with a small "°F", the condition (1u Medium, capitalised) over a caption "H x° · L y° · N mph DIR", then three day chips (caption day, 1.3u icon, high). "procs" and "threads" leave the header; uptime, load and the temperature status stay.
- **Glass column:** at the right of the clock row (replacing "● live"): the icon (1.6u) and "N°F" (1.5u ExtraLight), over a caption "H x° L y°".
- **Floating type:** a row under the date: icon (1.4u), "N°F" (1.05u Light, ink) and "condition · H x° L y°" (0.8u Light, inkSoft).
- With no weather data, the panel weather block, the column weather and the floating row are hidden.

## Non-goals

No alerts, no hourly forecast, no units setting (°F is fixed, as Alan asked), no clicking through.
