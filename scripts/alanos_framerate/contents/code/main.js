// Alan-OS Frame Rate: counts how often the focused window draws a new frame and, once a second,
// reports the rate to org.alanos.FrameRate (the System Display's code/framerate.py) while that
// window covers its whole screen. KWin only sees frames that reach the screen, so the rate tops
// out at the monitor's refresh rate.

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
    if (!window || !window.normalWindow) return false;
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
    if (fps < MIN_FPS || !coversScreen(watched)) return;
    const title = String(watched.caption || watched.resourceClass || "").replace(/\s+/g, " ").trim();
    callDBus("org.alanos.FrameRate", "/org/alanos/FrameRate", "org.alanos.FrameRate", "Report", title, fps.toFixed(1));
}

workspace.windowActivated.connect(watch);
watch(workspace.activeWindow);

const timer = new QTimer();
timer.interval = 1000;
timer.timeout.connect(report);
timer.start();
