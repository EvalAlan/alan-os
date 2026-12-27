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
            ok("5 and 15 minute load", isFinite(d.loadAverage5) && isFinite(d.loadAverage15), d.loadAverage5 + " " + d.loadAverage15);
            ok("process and thread counts", d.processCount > 10 && d.threadTotal >= d.processCount, d.processCount + " " + d.threadTotal);
            ok("temperatures named", d.temps.length >= 3 && d.temps.every(t => t.name.length > 0 && t.value > 0 && t.warn < t.hot), JSON.stringify(d.temps.map(t => t.name + " " + t.value)));
            ok("cpu temperature is in the list", d.temps.some(t => t.kind === "cpu" && t.value === d.cpuTemp));
            ok("parts and board split the list", d.partTemps.length + d.boardTemps.length === d.temps.length);
            ok("gpu power cap", d.gpuPowerCap > 50, d.gpuPowerCap);
            ok("gpu memory clock", d.gpuMemClockGHz > 0, d.gpuMemClockGHz);
            ok("gpu fan duty", d.gpuFanPercent >= 0 && d.gpuFanPercent <= 100, d.gpuFanPercent);
            ok("memory available and cached", d.memAvailable > 0 && d.memAvailable <= d.memTotal && d.memCached > 0, d.memAvailable + " " + d.memCached);
            ok("temperature history grows", d.cpuTempHistory.length >= 3, d.cpuTempHistory.length);
            ok("default route address first", d.addresses.length > 0 && /^\d+\.\d+\.\d+\.\d+$/.test(d.addresses[0].address), JSON.stringify(d.addresses));
            ok("no game without a fresh MangoHud log", d.gaming === (d.gameName !== "") && (d.gaming || (isNaN(d.gameFps) && d.fpsHistory.length === 0)), d.gameName);
            ok("disks listed", d.disks.length > 0 && d.disks.every(x => x.total > 0 && x.percent >= 0 && x.percent <= 100), JSON.stringify(d.disks.map(x => x.name)));
            ok("root's disk named", d.disks.length > 0 && d.disks[0].name === "root" && d.disks[0].disk.length > 0, JSON.stringify(d.disks.map(x => x.name + ":" + x.disk)));
            ok("root's drive temperature", d.diskTemp(d.disks[0].disk) !== null && d.diskTemp(d.disks[0].disk).value > 0, JSON.stringify(d.temps.map(t => t.name + ":" + t.disk)));
            ok("no temperature for an unknown disk", d.diskTemp("") === null && d.diskTemp("sdz") === null);
            const io = d.diskIo(d.disks[0].disk);
            ok("root's drive read and write", io !== null && io.read >= 0 && io.write >= 0, JSON.stringify(io));
            ok("no activity for an unknown disk", d.diskIo("") === null && d.diskIo("sdz") === null);
            ok("processes listed", d.processes.length > 5 && d.processes.length <= d.processRows && d.processes.every(p => p.name.length > 0 && isFinite(p.cpu)), JSON.stringify(d.processes.map(p => p.name)));
            ok("each app listed once", new Set(d.processes.map(p => p.name)).size === d.processes.length, JSON.stringify(d.processes.map(p => p.name + "×" + p.count)));
            // the biggest process of all is in some row's total, however its size would be written
            let biggest = 0;
            for (let r = 0; r < d.processModel.rowCount(); r++) biggest = Math.max(biggest, d.processMemory(r, 2) || 0);
            ok("raw memory in bytes", biggest > 50e6 && biggest < d.memTotal, biggest);
            ok("app memory is sane", d.processes.every(p => !(p.memory > d.memTotal)), JSON.stringify(d.processes.map(p => Math.round(p.memory / 1e6))));
            ok("disk mounts known", d.disks[0].mount === "/", JSON.stringify(d.disks.map(x => x.mount)));
            ok("mount names are quoted for the shell", d.shellQuote("/mnt/it's; rm $(x)") === "'/mnt/it'\\''s; rm $(x)'", d.shellQuote("/mnt/it's; rm $(x)"));
            ok("missing sensor is unknown", isNaN(d.val(bogus)));
            d.parseDisks("Filesystem 1B-blocks Used Mounted on\n/dev/nvme0n1p2 2000000000 1000000000 /\n/dev/sda1 3000000000 1000000000 /mnt/ssd2\n/dev/mapper/luks-1 4000000000 1000000000 /mnt/vault\n/dev/mmcblk0p1 5000000000 1000000000 /mnt/card");
            ok("df sources to disks", JSON.stringify(d.disks.map(x => x.name + ":" + x.disk)) === '["root:nvme0n1","ssd2:sda","vault:","card:mmcblk0"]', JSON.stringify(d.disks.map(x => x.name + ":" + x.disk)));
            ok("frame rate history skips unknown readings", JSON.stringify(d.pushReading([118], NaN)) === "[118]" && JSON.stringify(d.pushReading([118], 120)) === "[118,120]", JSON.stringify(d.pushReading([118], NaN)));
            // a machine without a tray weather widget has no station: that's allowed
            ok("weather station from the tray widget, if any", d.weatherSource === "" || d.weatherSource.indexOf("|weather|") > 0, d.weatherSource);
            // a late answer for a station that is no longer the tray's is ignored
            const before = d.weather;
            d.acceptWeather("other|weather|Elsewhere|1", { "Place": "Elsewhere", "Temperature": 30, "Temperature Unit": 6001 });
            ok("stale station's weather ignored", d.weather === before, JSON.stringify(d.weather));
            ok("weather known or still loading", d.weather === null || isFinite(d.weather.temp), JSON.stringify(d.weather));
            Qt.quit();
        }
    }
}
