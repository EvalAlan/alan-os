.pragma library
// Weather for the system display, from Plasma's weather engine (the same station the tray
// weather widget uses). Temperatures come out in °F and wind in mph; unknown values are NaN.

// KUnitConversion unit codes the engine reports
const CELSIUS = 6001, FAHRENHEIT = 6002, KELVIN = 6000;
const MPS = 9000, KMH = 9001, MPH = 9002;

function toF(v, unit) {
    const n = Number(v);
    if (v === "" || v === null || v === undefined || !isFinite(n)) return NaN;
    if (unit === FAHRENHEIT) return Math.round(n);
    if (unit === KELVIN) return Math.round((n - 273.15) * 9 / 5 + 32);
    return Math.round(n * 9 / 5 + 32);      // Celsius, the engine's usual unit
}

function toMph(v, unit) {
    const n = Number(v);
    if (v === "" || v === null || v === undefined || !isFinite(n)) return NaN;
    if (unit === KMH) return Math.round(n / 1.609344);
    if (unit === MPS) return Math.round(n * 2.236936);
    return Math.round(n);
}

// "Sun|weather-clear|sunny|8|7|1" → { day, icon, summary, high, low } (temps in the feed's unit)
function forecastDay(text) {
    const p = String(text || "").split("|");
    return p.length >= 5 ? { day: p[0], icon: p[1], summary: p[2], high: p[3], low: p[4] } : null;
}

// The engine's data map → { place, temp, condition, icon, high, low, wind, days: [{ day, icon, high, low }] },
// or null when there is nothing to show.
function parse(data) {
    if (!data || data["Temperature"] === undefined && data["Short Forecast Day 0"] === undefined) return null;
    const unit = Number(data["Temperature Unit"]) || CELSIUS;
    const days = [];
    for (let i = 0; i < (Number(data["Total Weather Days"]) || 7); i++) {
        const d = forecastDay(data["Short Forecast Day " + i]);
        if (d) days.push(d);
    }
    const today = days[0] || null;
    const current = String(data["Current Conditions"] || "");
    const icon = String(data["Condition Icon"] || "");
    // tonight's high is often blank or a placeholder ("N/U"): take the first real one
    const withHigh = days.slice(0, 2).find(d => isFinite(toF(d.high, unit)));
    const speed = toMph(data["Wind Speed"], Number(data["Wind Speed Unit"]));
    return {
        // the town alone: "North Tonawanda, United States, US" → "North Tonawanda"
        place: String(data["Place"] || "").split(",")[0].trim(),
        temp: toF(data["Temperature"], unit),
        condition: (current || (today ? today.summary : "")).toLowerCase(),
        icon: icon && icon !== "weather-none-available" ? icon : (today ? today.icon : "weather-none-available"),
        high: withHigh ? toF(withHigh.high, unit) : NaN,
        low: today ? toF(today.low, unit) : NaN,
        wind: isFinite(speed) ? speed + " mph" + (data["Wind Direction"] ? " " + data["Wind Direction"] : "") : "",
        // every day the station gives, for the forecast card when there is no fuller source
        outlook: days.map(d => ({ day: d.day, icon: d.icon, summary: d.summary, high: toF(d.high, unit), low: toF(d.low, unit), rain: NaN })),
        days: days.slice(1, 4).map(d => ({ day: d.day, icon: d.icon, high: toF(d.high, unit), low: toF(d.low, unit) }))
    };
}

// The tray weather widget's station, from the text of plasma-org.kde.plasma.desktop-appletsrc:
// "provider|weather|placeInfo", or "" when no weather widget has a station set.
function sourceFrom(text) {
    const groups = String(text || "").split(/\n(?=\[)/);
    for (const g of groups) {
        if (!/\[WeatherStation\]\s*$/m.test(g.split("\n")[0])) continue;
        const place = (g.match(/^placeInfo=(.*)$/m) || [])[1];
        const provider = (g.match(/^provider=(.*)$/m) || [])[1];
        if (place && provider) return provider + "|weather|" + place;
    }
    return "";
}

// ---- the forecast card: hour by hour and ten days ----
// Plasma's engine has no hourly numbers, so for a BBC station (the tray widget's default) the card
// reads the same BBC feed the engine does, for the same place. Other providers: "" (daily only).
function forecastUrl(source) {
    const p = String(source || "").split("|");
    const id = p[p.length - 1];
    return p[0] === "bbcukmet" && /^[A-Za-z0-9]+$/.test(id) && p.length > 3
        ? "https://weather-broker-cdn.api.bbci.co.uk/en/forecast/aggregated/" + id : "";
}

// BBC weather type numbers → icon names
const BBC_ICONS = {
    0: "clear-night", 1: "clear", 2: "few-clouds-night", 3: "few-clouds", 5: "mist", 6: "fog", 7: "clouds", 8: "overcast",
    9: "showers-scattered-night", 10: "showers-scattered-day", 11: "showers-scattered", 12: "showers-scattered",
    13: "showers-scattered-night", 14: "showers-scattered-day", 15: "showers",
    16: "snow-rain", 17: "snow-rain", 18: "snow-rain", 19: "hail", 20: "hail", 21: "hail",
    22: "snow-scattered-night", 23: "snow-scattered-day", 24: "snow-scattered", 25: "snow-scattered-night", 26: "snow-scattered-day", 27: "snow",
    28: "storm-night", 29: "storm-day", 30: "storm"
};
// light cloud (7) has one number for day and night, and its day icon has a sun in it
function bbcIcon(type, night) { return "weather-" + (night && type === 7 ? "clouds-night" : BBC_ICONS[type] || "none-available"); }

function reading(v) { return typeof v === "number" && isFinite(v) ? v : NaN; }

// The station's own clock, "2026-12-27T14" and "2026-12-27", from the feed's UTC offset
function stationTime(stamp, nowMs) {
    const m = /([+-])(\d\d):?(\d\d)$/.exec(String(stamp || ""));
    const offset = m ? (m[1] === "-" ? -1 : 1) * (Number(m[2]) * 60 + Number(m[3])) : 0;
    const iso = new Date(nowMs + offset * 60000).toISOString();
    return { hour: iso.slice(0, 13), day: iso.slice(0, 10) };
}

// The BBC feed → { hours: [{ hour (0–23), temp, icon, summary, rain }] (from now, 24 at most),
// days: [{ day, icon, summary, high, low, rain }] }, °F and % ; null when it isn't a forecast.
function parseForecast(feed, nowMs) {
    if (!feed || !Array.isArray(feed.forecasts)) return null;
    const now = stationTime(feed.lastUpdated || feed.issueDate, nowMs);
    const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    const hours = [], days = [];
    feed.forecasts.forEach((f, i) => {
        const r = f.summary && f.summary.report, sun = r && r.sunrise && r.sunset ? r : null;
        ((f.detailed && f.detailed.reports) || []).forEach(r => {
            const hour = String(r.timeslot || "").slice(0, 2);
            if (hours.length >= 24 || r.localDate + "T" + hour < now.hour) return;
            hours.push({ hour: Number(hour), temp: reading(r.temperatureF), icon: bbcIcon(r.weatherType, !!sun && (r.timeslot < sun.sunrise || r.timeslot >= sun.sunset)), summary: r.weatherTypeText || "", rain: reading(r.precipitationProbabilityInPercent) });
        });
        if (!r || !r.localDate) return;
        // in the evening, and until morning, the first entry is only the night that's left
        const tonight = i === 0 && !!feed.isNight;
        days.push({
            day: tonight ? "Tonight" : r.localDate === now.day ? "Today" : names[new Date(r.localDate + "T00:00:00Z").getUTCDay()],
            icon: bbcIcon(r.weatherType, tonight), summary: r.weatherTypeText || "",
            high: tonight ? NaN : reading(r.maxTempF), low: reading(r.minTempF), rain: reading(r.precipitationProbabilityInPercent)
        });
    });
    return hours.length || days.length ? { hours: hours, days: days } : null;
}
