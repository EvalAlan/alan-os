.pragma library

// True when a Plasma version string such as "6.8.4" is at least major.minor.
function atLeast(version, major, minor) {
    const parts = String(version || "").split(".").map(n => parseInt(n) || 0);
    return parts[0] > major || (parts[0] === major && (parts[1] || 0) >= minor);
}

// Brightness as a percentage of a display's own range, and back. Never goes fully dark.
function percent(value, max) { return max > 0 ? Math.round(value * 100 / max) : 0; }
function fromPercent(pct, max) {
    return Math.max(Math.ceil(max / 100), Math.min(max, Math.round(max * pct / 100)));
}
