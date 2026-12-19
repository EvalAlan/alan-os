// Alan-OS Frame Rate: counts how often the focused window draws a new frame and, once a second,
// reports the rate to org.alanos.FrameRate (the System Display's code/framerate.py), which keeps
// it if the window covers its whole screen or Steam launched it. KWin only sees frames that reach
// the screen, so the rate tops out at the monitor's refresh rate.

// below this the window is idle (a blinking text cursor), not a game
const MIN_FPS = 10;

let watched = null;
let frames = 0;
let since = Date.now();

function onDamaged() { frames++; }

function watch(window) {
    if (watched) {
        try { watched.damaged.disconnect(onDamaged); } catch (e) { /* already closed */ }
    }
    watched = window;
    frames = 0;
    since = Date.now();
    if (window) window.damaged.connect(onDamaged);
}

function coversScreen(window) {
    if (window.fullScreen) return true;
    const area = workspace.clientArea(KWin.FullScreenArea, window.output, workspace.currentDesktop);
    const g = window.frameGeometry;
    return g.x === area.x && g.y === area.y && g.width === area.width && g.height === area.height;
}

function report() {
    const now = Date.now();
    const fps = frames * 1000 / Math.max(1, now - since);
    frames = 0;
    since = now;
    if (fps < MIN_FPS || !watched || !watched.normalWindow) return;
    const title = String(watched.caption || watched.resourceClass || "").replace(/\s+/g, " ").trim();
    // the helper checks the process for Steam's game id, which a script inside KWin can't read
    callDBus("org.alanos.FrameRate", "/org/alanos/FrameRate", "org.alanos.FrameRate", "Report",
             title, fps.toFixed(1), String(watched.pid || 0), coversScreen(watched) ? "1" : "0");
}

workspace.windowActivated.connect(watch);
watch(workspace.activeWindow);

const timer = new QTimer();
timer.interval = 1000;
timer.timeout.connect(report);
timer.start();
