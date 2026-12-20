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
