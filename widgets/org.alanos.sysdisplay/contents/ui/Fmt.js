.pragma library
// Formatting for the system display. Every function returns "—" for a value that isn't known.

function known(v) { return typeof v === "number" && isFinite(v); }

function pct(v) { return known(v) ? Math.round(v) + "%" : "—"; }

function temp(v) { return known(v) && v > 0 ? Math.round(v) + "°" : "—"; }

// A GPU fan: "1240 rpm · 35%", or "stopped" when the card has turned it off because it is cool
// (most AMD and NVIDIA cards stop their fans below about 50–60 °C).
function fan(rpm, percent) {
    if (!known(rpm)) return "—";
    if (rpm === 0) return "stopped";
    return Math.round(rpm) + " rpm" + (known(percent) ? " · " + Math.round(percent) + "%" : "");
}

function num(v, digits) { return known(v) ? v.toFixed(digits === undefined ? 0 : digits) : "—"; }

function bytes(v) {
    if (!known(v)) return "—";
    const units = ["B", "K", "M", "G", "T", "P"];
    let i = 0;
    while (Math.abs(v) >= 1024 && i < units.length - 1) { v /= 1024; i++; }
    return (v >= 100 || i === 0 ? v.toFixed(0) : v.toFixed(1)) + " " + units[i];
}

// bytes per second, as MB/s with one decimal (KB/s below 1 MB/s)
function rate(v) {
    if (!known(v)) return "—";
    if (v < 1024 * 1024) return (v / 1024).toFixed(0) + " KB/s";
    return (v / 1024 / 1024).toFixed(1) + " MB/s";
}

function duration(s) {
    if (!known(s)) return "—";
    const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
    return (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
}

// colour for a temperature: normal, amber from warnAt (75 °C), red from hotAt (90 °C)
function tempColor(v, normal, warn, hot, warnAt, hotAt) {
    if (!known(v)) return normal;
    return v >= (hotAt || 90) ? hot : v >= (warnAt || 75) ? warn : normal;
}

// colour for a fill level: amber from 85 %
function fillColor(p, normal, warn) { return known(p) && p >= 85 ? warn : normal; }

// a rate split for big-number layouts: { value: "12.4", unit: "MB/s" }, or { "—", "" } if unknown
function rateParts(v) {
    if (!known(v)) return { value: "—", unit: "" };
    const p = rate(v).split(" ");
    return { value: p[0], unit: p[1] };
}

// one-line temperature status from the CPU and GPU junction temperatures
function tempStatus(cpu, gpu) {
    const t = [cpu, gpu].filter(x => known(x) && x > 0);
    if (!t.length) return { level: "unknown", text: "● temps unknown" };
    const hottest = Math.max.apply(null, t);
    if (hottest >= 90) return { level: "hot", text: "● running hot", value: hottest };
    if (hottest >= 75) return { level: "warm", text: "● warm", value: hottest };
    return { level: "normal", text: "● all temps normal", value: hottest };
}

// "peak 48% · avg 12%" over a history list (percentages); "" while it is empty
function peakAvg(list) {
    const v = (list || []).filter(known);
    if (!v.length) return "";
    const peak = Math.max.apply(null, v), avg = v.reduce((a, b) => a + b, 0) / v.length;
    return "peak " + pct(peak) + " · avg " + pct(avg);
}

// the lowest known reading above 0 in a history (a game's worst frame rate); NaN if none
function lowest(list) {
    const v = (list || []).filter(x => known(x) && x > 0);
    return v.length ? Math.min.apply(null, v) : NaN;
}
