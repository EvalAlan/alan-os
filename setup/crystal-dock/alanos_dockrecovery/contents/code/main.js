// Crystal Dock resolves its configured screen number at startup. If it restarted
// on a different output while a monitor was absent, refresh it when outputs return.
function outputNames() {
    return Array.from(workspace.screens).map(output => output.name).sort().join(",");
}

let connected = outputNames();
const refresh = new QTimer();
refresh.singleShot = true;
refresh.interval = 1200;
refresh.timeout.connect(() => {
    const current = outputNames();
    if (current === connected || !current)
        return;

    connected = current;
    callDBus("org.freedesktop.systemd1", "/org/freedesktop/systemd1",
        "org.freedesktop.systemd1.Manager", "TryRestartUnit", "alanos-dock.service", "replace");
});
workspace.screensChanged.connect(() => refresh.start());
