// Alan-OS Game Mode: tells org.alanos.GameMode (setup/modes/alanos-mode) about each new window's
// process. The helper checks whether Steam or Lutris started it, which a script inside KWin can't read.
function opened(window) {
    if (window.normalWindow && window.pid > 0)
        callDBus("org.alanos.GameMode", "/org/alanos/GameMode", "org.alanos.GameMode", "Window", String(window.pid));
}
workspace.windowAdded.connect(opened);
