.pragma library
// The focused full-screen window's or Steam game's frame rate, from sensors.sh's "framerate" line:
// "framerate <reported at, Unix s> <frames per second> <window title>".

// KWin reports every second; older than this, the window has closed or stopped drawing
const STALE_SECONDS = 4;

// { name, fps, frametime (ms) }, or null when no game is drawing
function parse(lines, nowSeconds) {
    const line = lines.find(l => l.startsWith("framerate "));
    if (!line) return null;
    const f = line.slice(10).trim().split(" "), at = Number(f[0]), fps = Number(f[1]);
    const name = f.slice(2).join(" ");
    if (!(nowSeconds - at <= STALE_SECONDS) || !(fps > 0)) return null;
    return { name: name.length > 40 ? name.slice(0, 39) + "…" : name || "Full screen", fps: fps, frametime: 1000 / fps };
}
