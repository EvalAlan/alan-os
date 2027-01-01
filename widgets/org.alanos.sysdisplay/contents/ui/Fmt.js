.pragma library
// Formatting for the system display. Every function returns "—" for a value that isn't known.

function known(v) { return typeof v === "number" && isFinite(v); }

function pct(v) { return known(v) ? Math.round(v) + "%" : "—"; }

function temp(v) { return known(v) && v > 0 ? Math.round(v) + "°C" : "—"; }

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

// worth noticing, above the background chatter of an idle desktop (bytes/s)
const BUSY_DISK = 1024 * 1024, BUSY_NET = 128 * 1024;
function busy(v, from) { return known(v) && v >= from; }

// "r 0 KB/s · w 5.2 MB/s" with each busy side in the bright colour and each idle one in the soft one
function readWrite(read, write, bright, soft) {
    const part = (name, v) => "<font color='" + (busy(v, BUSY_DISK) ? bright : soft) + "'>" + name + " " + rate(v) + "</font>";
    return part("r", read) + "<font color='" + soft + "'> · </font>" + part("w", write);
}

// the busiest moment in the download and upload histories, and the graph's scale for it: never
// finer than 100 KB/s, so a trickle stays a low line instead of filling the graph
function netPeak(down, up) {
    const v = (down || []).concat(up || []).filter(known);
    return v.length ? Math.max.apply(null, v) : NaN;
}
function netScale(down, up) { return Math.max(100 * 1024, (netPeak(down, up) || 0) * 1.15); }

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

// a temperature inside styled text: coloured only from amber up
function tempMark(v, warn, hot) {
    const c = tempColor(v, "", warn, hot);
    return c === "" ? temp(v) : "<font color='" + c + "'>" + temp(v) + "</font>";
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
