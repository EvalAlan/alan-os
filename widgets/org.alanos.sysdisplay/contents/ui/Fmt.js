.pragma library
// Formatting for the system display. Every function returns "—" for a value that isn't known.

function known(v) { return typeof v === "number" && isFinite(v); }

function pct(v) { return known(v) ? Math.round(v) + "%" : "—"; }

function temp(v) { return known(v) && v > 0 ? Math.round(v) + "°" : "—"; }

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

// colour for a temperature: normal, amber from 75 °C, red from 90 °C
function tempColor(v, normal, warn, hot) {
    if (!known(v)) return normal;
    return v >= 90 ? hot : v >= 75 ? warn : normal;
}

// colour for a fill level: amber from 85 %
function fillColor(p, normal, warn) { return known(p) && p >= 85 ? warn : normal; }
