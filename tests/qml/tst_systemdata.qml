import QtQuick
import org.kde.ksysguard.sensors as Sensors
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// Live check against this machine's stats service. Run via tests/test_sysdisplay_qml.sh
Item {
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SystemData { id: d }
    Sensors.Sensor { id: bogus; sensorId: "gpu/gpu9/doesNotExist" }
    Timer {
        interval: 9000; running: true
        onTriggered: {
            ok("cpu usage known", isFinite(d.cpuUsage), d.cpuUsage);
            ok("thread count is real", d.cpuCount >= 2, d.cpuCount);
            ok("one value per thread", d.cores.length === d.cpuCount, d.cores.length + "/" + d.cpuCount);
            ok("gpu power known", d.gpuPower > 0, d.gpuPower);
            ok("process cpu is a share of the whole CPU", d.processes.every(p => p.cpu <= 100), JSON.stringify(d.processes.map(p => p.cpu)));
            ok("memory known", d.memTotal > 0 && d.memUsed > 0, d.memUsed + "/" + d.memTotal);
            ok("cpu history grows", d.cpuHistory.length >= 3 && d.cpuHistory.length <= d.historyLength, d.cpuHistory.length);
            ok("hostname", d.hostname.length > 0, d.hostname);
            ok("uptime", d.uptime > 0, d.uptime);
            ok("cpu temperature (k10temp)", d.cpuTemp > 10 && d.cpuTemp < 110, d.cpuTemp);
            ok("load average", isFinite(d.loadAverage), d.loadAverage);
            ok("disks listed", d.disks.length > 0 && d.disks.every(x => x.total > 0 && x.percent >= 0 && x.percent <= 100), JSON.stringify(d.disks.map(x => x.name)));
            ok("processes listed", d.processes.length >= 1 && d.processes.length <= 5 && d.processes.every(p => p.name.length > 0 && isFinite(p.cpu)), JSON.stringify(d.processes.map(p => p.name)));
            ok("missing sensor is unknown", isNaN(d.val(bogus)));
            Qt.quit();
        }
    }
}
