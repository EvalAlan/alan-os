import QtQuick
import org.kde.ksysguard.sensors as Sensors
import org.kde.ksysguard.process as Process
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.plasma5support as P5Support

// Every number the system display shows, shared by all three styles so switching style keeps
// the history. Unknown values are NaN (shown as "—").
Item {
    id: data
    visible: false

    readonly property int historyLength: 90

    function val(sensor) {
        const v = sensor.value;
        return sensor.status === Sensors.Sensor.Ready && typeof v === "number" && isFinite(v) ? v : NaN;
    }
    function str(sensor) { return sensor.status === Sensors.Sensor.Ready && sensor.value !== undefined ? String(sensor.value) : ""; }

    // ---- CPU ----
    Sensors.Sensor { id: cpuUsageS; sensorId: "cpu/all/usage"; updateRateLimit: 1000 }
    Sensors.Sensor { id: cpuFreqS; sensorId: "cpu/all/averageFrequency"; updateRateLimit: 1000 }
    readonly property real cpuUsage: val(cpuUsageS)
    readonly property real cpuFreqGHz: val(cpuFreqS) / 1000
    property int cpuCount: 0            // threads, from nproc (ksystemstats' cpuCount counts packages)
    property real cpuTemp: NaN          // from k10temp (ksystemstats reports 0 on this CPU)
    property real loadAverage: NaN
    property var cores: []
    Instantiator {
        id: coreSensors
        model: data.cpuCount
        delegate: Sensors.Sensor { sensorId: "cpu/cpu" + index + "/usage"; updateRateLimit: 1000 }
    }

    // ---- GPU ----
    Sensors.Sensor { id: gpuUsageS; sensorId: "gpu/gpu0/usage"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuTempS; sensorId: "gpu/gpu0/temperature"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuJunctionS; sensorId: "gpu/gpu0/temp2"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuMemTempS; sensorId: "gpu/gpu0/temp3"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuFanS; sensorId: "gpu/gpu0/fan1"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuPowerS; sensorId: "gpu/gpu0/power1"; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuClockS; sensorId: "gpu/gpu0/coreFrequency"; updateRateLimit: 1000 }
    Sensors.Sensor { id: vramUsedS; sensorId: "gpu/gpu0/usedVram"; updateRateLimit: 1000 }
    Sensors.Sensor { id: vramTotalS; sensorId: "gpu/gpu0/totalVram" }
    readonly property real gpuUsage: val(gpuUsageS)
    readonly property real gpuTemp: val(gpuTempS)
    readonly property real gpuJunction: val(gpuJunctionS)
    readonly property real gpuMemTemp: val(gpuMemTempS)
    readonly property real gpuFan: val(gpuFanS)
    readonly property real gpuPower: val(gpuPowerS)
    readonly property real gpuClockGHz: val(gpuClockS) / 1000
    readonly property real vramUsed: val(vramUsedS)
    readonly property real vramTotal: val(vramTotalS)

    // ---- memory ----
    Sensors.Sensor { id: memUsedS; sensorId: "memory/physical/used"; updateRateLimit: 1000 }
    Sensors.Sensor { id: memTotalS; sensorId: "memory/physical/total" }
    Sensors.Sensor { id: swapUsedS; sensorId: "memory/swap/used"; updateRateLimit: 1000 }
    Sensors.Sensor { id: swapTotalS; sensorId: "memory/swap/total" }
    readonly property real memUsed: val(memUsedS)
    readonly property real memTotal: val(memTotalS)
    readonly property real memPercent: memUsed / memTotal * 100
    readonly property real swapUsed: val(swapUsedS)
    readonly property real swapTotal: val(swapTotalS)

    // ---- network and disk activity ----
    Sensors.Sensor { id: downS; sensorId: "network/all/download"; updateRateLimit: 1000 }
    Sensors.Sensor { id: upS; sensorId: "network/all/upload"; updateRateLimit: 1000 }
    Sensors.Sensor { id: diskReadS; sensorId: "disk/all/read"; updateRateLimit: 1000 }
    Sensors.Sensor { id: diskWriteS; sensorId: "disk/all/write"; updateRateLimit: 1000 }
    readonly property real netDown: val(downS)
    readonly property real netUp: val(upS)
    readonly property real diskRead: val(diskReadS)
    readonly property real diskWrite: val(diskWriteS)

    // ---- system ----
    Sensors.Sensor { id: hostS; sensorId: "os/system/hostname" }
    Sensors.Sensor { id: osS; sensorId: "os/system/prettyName" }
    Sensors.Sensor { id: kernelS; sensorId: "os/kernel/version" }
    Sensors.Sensor { id: plasmaS; sensorId: "os/plasma/plasmaVersion" }
    Sensors.Sensor { id: uptimeS; sensorId: "os/system/uptime"; updateRateLimit: 1000 }
    readonly property string hostname: str(hostS)
    readonly property string osName: str(osS)
    readonly property string kernel: str(kernelS)
    readonly property string plasmaVersion: str(plasmaS)
    readonly property real uptime: val(uptimeS)

    // ---- disks: mounted filesystems from df, every 30 s ----
    property var disks: []      // [{ name, used, total, percent }]

    // ---- history (newest last) ----
    property var cpuHistory: []
    property var gpuHistory: []
    property var memHistory: []
    property var downHistory: []
    property var upHistory: []

    function push(list, v) {
        const out = list.slice(Math.max(0, list.length - historyLength + 1));
        out.push(isFinite(v) ? v : 0);
        return out;
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const c = [];
            for (let i = 0; i < coreSensors.count; i++) {
                const s = coreSensors.objectAt(i);
                c.push(s ? data.val(s) : NaN);
            }
            data.cores = c;
            data.cpuHistory = data.push(data.cpuHistory, data.cpuUsage);
            data.gpuHistory = data.push(data.gpuHistory, data.gpuUsage);
            data.memHistory = data.push(data.memHistory, data.memPercent);
            data.downHistory = data.push(data.downHistory, data.netDown);
            data.upHistory = data.push(data.upHistory, data.netUp);
        }
    }

    // ---- small reads that ksystemstats doesn't cover ----
    // CPU temperature (k10temp Tctl) and load average every 2 s; disk usage every 30 s.
    readonly property string fastCmd: "sh -c 't=; for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name)\" = k10temp ] && t=$(cat $h/temp1_input) && break; done; echo \"$t\"; cat /proc/loadavg'"
    // threads, read once; df is separate and time-limited because a stuck network mount can hang it
    readonly property string threadsCmd: "nproc"
    property string diskCmd: "timeout 5 df -B1 --output=size,used,target -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs -x vfat"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, out) => {
            disconnectSource(source);
            const text = out["stdout"] || "";
            if (source === data.fastCmd) data.parseFast(text);
            else if (source === data.diskCmd) data.parseDisks(text);
            else if (source === data.threadsCmd) { const t = parseInt(text); if (t > 0) data.cpuCount = t; }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exec.connectSource(data.fastCmd) }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exec.connectSource(data.diskCmd) }
    Component.onCompleted: exec.connectSource(threadsCmd)

    function parseFast(text) {
        const lines = text.split("\n");
        const milli = parseInt(lines[0]);
        cpuTemp = isFinite(milli) && milli > 0 ? milli / 1000 : NaN;
        const load = parseFloat((lines[1] || "").split(" ")[0]);
        loadAverage = isFinite(load) ? load : NaN;
    }

    function parseDisks(text) {
        const seen = {}, out = [];
        text.split("\n").slice(1).forEach(line => {
            const f = line.trim().split(/\s+/);
            if (f.length < 3) return;
            const total = Number(f[0]), used = Number(f[1]), target = f.slice(2).join(" ");
            if (!(total > 1e9) || seen[total + ":" + used]) return;   // skip tiny mounts and bind mounts of the same disk
            seen[total + ":" + used] = true;
            const name = target === "/" ? "root" : target.split("/").pop();
            out.push({ name: name, used: used, total: total, percent: used / total * 100 });
        });
        disks = out;
    }

    // ---- top processes by CPU ----
    // Watching every process costs about 1% of a core, so it runs in short bursts: on for
    // 3 s (two samples, enough for CPU use), then off; the list refreshes every 10 s.
    property var processes: []  // [{ name, cpu (% of the whole CPU), memory (bytes, NaN if unknown) }]
    Process.ProcessDataModel { id: procModel; enabled: false; enabledAttributes: ["name", "usage", "vmRSS"] }
    KItemModels.KSortFilterProxyModel {
        id: procSorted
        sourceModel: procModel
        sortColumn: 1
        sortRoleName: "Value"
        sortOrder: Qt.DescendingOrder
    }
    function number(s) {
        const m = String(s || "").replace(/[\u200b\s]/g, "").match(/^([\d.]+)(%|KiB|MiB|GiB|TiB|B)?$/);
        if (!m) return NaN;
        const mult = { "KiB": 1024, "MiB": 1024 ** 2, "GiB": 1024 ** 3, "TiB": 1024 ** 4 };
        return parseFloat(m[1]) * (mult[m[2]] || 1);
    }
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { procModel.enabled = true; readProcesses.tries = 0; readProcesses.restart(); }
    }
    Timer {
        id: readProcesses
        property int tries: 0
        interval: tries ? 1000 : 3000
        onTriggered: {
            // CPU use needs two samples; if they aren't in yet, keep watching a little longer
            if (!isFinite(data.number(procSorted.data(procSorted.index(0, 1), Qt.DisplayRole))) && ++tries < 6) {
                restart();
                return;
            }
            // the five busiest processes that have a CPU reading (new ones have none yet)
            const rows = [], n = procSorted.rowCount();
            for (let r = 0; r < n && rows.length < 5; r++) {
                const cpu = data.number(procSorted.data(procSorted.index(r, 1), Qt.DisplayRole));
                if (!isFinite(cpu)) continue;
                rows.push({
                    name: procSorted.data(procSorted.index(r, 0), Qt.DisplayRole),
                    cpu: data.cpuCount > 0 ? cpu / data.cpuCount : cpu,
                    memory: data.number(procSorted.data(procSorted.index(r, 2), Qt.DisplayRole))
                });
            }
            data.processes = rows;
            procModel.enabled = false;
        }
    }
}
