import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Night Light through Alan-OS's helper, which keeps to the sunset schedule.
Item {
    id: root
    property bool active: false        // the Control Centre is open
    property bool available: false     // the helper is installed
    property bool warm: false
    property string text: ""
    property int warmth: 3400          // kelvin: lower is warmer
    property string helper: '"${XDG_DATA_HOME:-$HOME/.local/share}/alanos/bin/alanos-nightlight"'

    function toggle() { run("toggle"); }
    function setWarmth(k) { warmth = k; run("warmth " + Math.round(k)); }
    function preview(k) { call("preview u " + Math.round(k)); }
    function stopPreview() { call("stopPreview"); }

    function run(args) { exec.connectSource("sh -c '" + helper + " " + args + "'"); }
    function call(args) {
        exec.connectSource("busctl --user call org.kde.KWin.NightLight /org/kde/KWin/NightLight org.kde.KWin.NightLight " + args);
    }
    function read(out) {
        try {
            const s = JSON.parse(out);
            warm = s.warm; text = s.text; warmth = s.warmth; available = true;
        } catch (e) { /* not the helper's answer */ }
    }

    onActiveChanged: if (active) run("status")
    Component.onCompleted: run("status")
    Timer { interval: 30000; repeat: true; running: root.active; onTriggered: root.run("status") }
    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => { disconnectSource(source); root.read(data.stdout || ""); }
    }
}
