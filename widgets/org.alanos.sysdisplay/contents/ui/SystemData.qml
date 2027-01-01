import QtQuick
import org.kde.ksysguard.sensors as Sensors
import org.kde.ksysguard.process as Process
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.plasma5support as P5Support
import "Temps.js" as Temps
import "Game.js" as Game
import "Weather.js" as Weather
import "Ai.js" as Ai
import "Processes.js" as Processes
import "DiskUse.js" as DiskUse
import "LongHistory.js" as LongHistory
import "Power.js" as Power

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
    property real cpuPower: NaN         // W, over the last 2 s; NaN until setup/cpu-power.sh has run
    property var cpuEnergy: null        // the last energy counter reading (Power.js)
    readonly property real totalPower: cpuPower + gpuPower      // CPU and GPU only: nothing measures the rest
    property real loadAverage: NaN      // 1 minute
    property real loadAverage5: NaN
    property real loadAverage15: NaN
    property real threadTotal: NaN      // every thread on the system
    property real processCount: NaN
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
    property real gpuFanPercent: NaN    // the fan's duty, 0–100 (0 when the fan is stopped)
    property real gpuPowerCap: NaN      // W
    property real gpuMemClockGHz: NaN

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
    property real memAvailable: NaN     // bytes, from /proc/meminfo
    property real memCached: NaN

    // ---- temperatures: every sensor the kernel reports, named (see Temps.js) ----
    property var temps: []      // [{ key, kind, name, value, warn, hot }]
    readonly property var boardTemps: temps.filter(t => t.kind === "board")
    readonly property var partTemps: temps.filter(t => t.kind !== "board")
    readonly property real ssdTemp: { const t = temps.find(t => t.kind === "ssd"); return t ? t.value : NaN; }

    // ---- network and disk activity ----
    Sensors.Sensor { id: downS; sensorId: "network/all/download"; updateRateLimit: 1000 }
    Sensors.Sensor { id: upS; sensorId: "network/all/upload"; updateRateLimit: 1000 }
    Sensors.Sensor { id: diskReadS; sensorId: "disk/all/read"; updateRateLimit: 1000 }
    Sensors.Sensor { id: diskWriteS; sensorId: "disk/all/write"; updateRateLimit: 1000 }
    readonly property real netDown: val(downS)
    readonly property real netUp: val(upS)
    readonly property real diskRead: val(diskReadS)
    readonly property real diskWrite: val(diskWriteS)
    // ---- the focused full-screen window's frame rate, counted by KWin (Game.js) ----
    property string gameName: ""        // "" when no game is running
    readonly property bool gaming: gameName !== ""
    property real gameFps: NaN
    property real gameFrametime: NaN    // ms, from the frame rate
    property var fpsHistory: []         // this game only

    // ---- a local AI model served by llama.cpp (Ai.js) ----
    property string aiModel: ""         // "" when no model is up
    readonly property bool aiRunning: aiModel !== ""
    property string aiState: ""         // loading, reading (the prompt), generating, idle
    property string aiQuant: ""         // "MXFP4 MoE"
    property real aiRate: NaN           // tokens per second right now
    property real aiLastRate: NaN       // the latest run's average
    readonly property real aiSpeed: aiState === "generating" && isFinite(aiRate) ? aiRate : aiLastRate
    property real aiContext: NaN        // tokens in use
    property real aiContextSize: NaN
    property var aiHistory: []          // tokens per second, this model only; 0 while idle

    property var addresses: []  // [{ name, address }]: the default route's interface first, then VPNs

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
    property var disks: []      // [{ name, mount, used, total, percent, disk ("nvme0n1", "sda"; "" if unknown) }]
    // a mounted disk's temperature reading from temps, or null
    function diskTemp(disk) { return disk ? temps.find(t => t.disk === disk) || null : null; }
    // the drives behind the mounts, each once; a string so the 30 s df refresh only
    // rebuilds the sensors when a drive comes or goes
    readonly property string driveNames: disks.map(d => d.disk).filter((d, i, all) => d && all.indexOf(d) === i).join(" ")
    property var driveSensors: ({})     // "sda" -> its read and write sensors
    Instantiator {
        model: data.driveNames ? data.driveNames.split(" ") : []
        delegate: QtObject {
            required property string modelData
            readonly property Sensors.Sensor readS: Sensors.Sensor { sensorId: "disk/" + modelData + "/read"; updateRateLimit: 1000 }
            readonly property Sensors.Sensor writeS: Sensors.Sensor { sensorId: "disk/" + modelData + "/write"; updateRateLimit: 1000 }
        }
        onObjectAdded: (i, o) => { data.driveSensors = Object.assign({}, data.driveSensors, { [o.modelData]: o }); }
        onObjectRemoved: (i, o) => {
            const left = Object.assign({}, data.driveSensors);
            if (left[o.modelData] === o) delete left[o.modelData];
            data.driveSensors = left;
        }
    }
    // a drive's activity in bytes/s, { read, write }, or null for a mount without a known drive.
    // Two mounts on one drive show the same numbers, like the temperature.
    function diskIo(disk) {
        const d = disk ? driveSensors[disk] : null;
        return d ? { read: val(d.readS), write: val(d.writeS) } : null;
    }

    // ---- history (newest last) ----
    property var cpuHistory: []
    property var gpuHistory: []
    property var memHistory: []
    property var downHistory: []
    property var upHistory: []
    property var cpuTempHistory: []
    property var gpuTempHistory: []     // junction (hotspot)
    property var ssdTempHistory: []

    function push(list, v) {
        const out = list.slice(Math.max(0, list.length - historyLength + 1));
        out.push(isFinite(v) ? v : 0);
        return out;
    }
    // like push, but an unknown reading is left out rather than drawn as 0: a game's first
    // second has no frame rate yet, and a 0 there draws a plunge that never happened
    function pushReading(list, v) {
        return isFinite(v) ? push(list, v) : list;
    }

    // 24 hours for the detail cards, changed in place; longTick counts its points
    property var longHistory: LongHistory.create()
    property int longTick: 0

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const known = t => t > 0 ? t : NaN;
            if (LongHistory.feed(data.longHistory, Object.assign(LongHistory.sensors(data.temps), {
                cpu: data.cpuUsage, cpuTemp: known(data.cpuTemp), cpuPower: data.cpuPower, gpu: data.gpuUsage, gpuTemp: known(data.gpuJunction), gpuPower: data.gpuPower,
                memory: data.memPercent, swap: data.swapTotal > 0 ? data.swapUsed / data.swapTotal * 100 : NaN,
                down: data.netDown, up: data.netUp
            }), Date.now() / 1000)) data.longTick++;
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
            data.cpuTempHistory = data.push(data.cpuTempHistory, data.cpuTemp);
            data.gpuTempHistory = data.push(data.gpuTempHistory, data.gpuJunction);
            data.ssdTempHistory = data.push(data.ssdTempHistory, data.ssdTemp);
            data.fpsHistory = data.gaming ? data.pushReading(data.fpsHistory, data.gameFps) : [];
            data.aiHistory = data.aiRunning && data.aiState !== "loading" ? data.pushReading(data.aiHistory, data.aiRate) : [];
        }
    }

    // ---- what takes up space on a drive, for the Storage card (../code/diskuse.py) ----
    // Asked for only when the card shows a drive. The last measurement shows at once; an old one
    // is measured again in the background at idle priority (minutes for a big hard drive).
    property var diskUse: ({})          // mount → DiskUse.index result
    property var measuring: ({})        // mount → true while a measurement runs
    function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function useCommand(mode, mount) {
        const script = decodeURIComponent(Qt.resolvedUrl("../code/diskuse.py").toString().replace(/^file:\/\//, ""));
        return "python3 -I " + shellQuote(script) + " " + mode + " " + shellQuote(mount);
    }
    P5Support.DataSource {
        id: useExec
        engine: "executable"
        property var asked: ({})        // command → { mode, mount }
        function ask(mode, mount) {
            const cmd = data.useCommand(mode, mount);
            asked[cmd] = { mode: mode, mount: mount };
            connectSource(cmd);
        }
        onNewData: (source, out) => {
            disconnectSource(source);
            const a = asked[source];
            if (!a) return;
            delete asked[source];
            let use = null;
            try { use = DiskUse.index(JSON.parse(out["stdout"] || "{}")); } catch (e) {}
            if (use) data.diskUse = Object.assign({}, data.diskUse, { [a.mount]: use });
            if (a.mode === "scan") data.measuring = Object.assign({}, data.measuring, { [a.mount]: false });
            else if (DiskUse.stale(use, Date.now() / 1000)) data.measureDisk(a.mount);
        }
    }
    function openDiskUse(mount) {
        if (diskUse[mount]) { if (DiskUse.stale(diskUse[mount], Date.now() / 1000)) measureDisk(mount); }
        else if (!measuring[mount]) useExec.ask("show", mount);
    }
    function measureDisk(mount) {
        if (measuring[mount]) return;
        measuring = Object.assign({}, measuring, { [mount]: true });
        useExec.ask("scan", mount);
    }

    // ---- small reads that ksystemstats doesn't cover ----
    // Temperatures, GPU fan and clocks, load, process count and memory detail every 2 s
    // (../code/sensors.sh); disk usage and IP addresses every 30 s.
    readonly property string fastCmd: "sh '" + decodeURIComponent(Qt.resolvedUrl("../code/sensors.sh").toString().replace(/^file:\/\//, "")) + "'"
    // the default route's interface, then every interface's IPv4 address
    readonly property string netCmd: "sh -c 'ip -4 route show default; echo --; ip -4 -br addr'"
    // threads, read once; df is separate and time-limited because a stuck network mount can hang it
    readonly property string threadsCmd: "nproc"
    // the tray weather widget's station, re-read every minute so a new location there shows soon
    readonly property string stationCmd: "sh -c 'cat \"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\"'"
    property string diskCmd: "timeout 5 df -B1 --output=source,size,used,target -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs -x vfat"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, out) => {
            disconnectSource(source);
            const text = out["stdout"] || "";
            if (source === data.fastCmd) data.parseFast(text);
            else if (source === data.diskCmd) data.parseDisks(text);
            else if (source === data.netCmd) data.parseAddresses(text);
            else if (source === data.threadsCmd) { const t = parseInt(text); if (t > 0) data.cpuCount = t; }
            else if (source === data.stationCmd) data.weatherSource = Weather.sourceFrom(text);
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exec.connectSource(data.fastCmd) }
    Timer {
        interval: 30000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { exec.connectSource(data.diskCmd); exec.connectSource(data.netCmd) }
    }
    Component.onCompleted: exec.connectSource(threadsCmd)

    // ---- the local AI model: llama-server's /models every 5 s, then the model itself every
    // second while one is up (each a quick local HTTP request). llama-server counts a /slots
    // request as use, so asking for it all the time would keep an idle model from ever falling
    // asleep (--sleep-idle-seconds) and freeing its memory. /metrics doesn't count: it's asked
    // until the model works, and /slots only while it does. ----
    property string aiServer: ""        // the server that answered ("" while looking)
    property var aiPick: null           // Ai.model's answer
    property var aiSpeedTrack: null     // Ai.step's state
    property int aiTick: 0
    function fetch(url, done, wait) {   // done(the answer's text, or null); wait: ms, short by default for local servers
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            done(x.status === 200 ? x.responseText : null);
        };
        x.open("GET", url);
        x.timeout = wait || 900;
        x.send();
    }
    function getJson(url, done, wait) {
        data.fetch(url, text => {
            let j = null;
            if (text !== null) { try { j = JSON.parse(text); } catch (e) {} }
            done(j);
        }, wait);
    }
    function setAiModel(pick, base, info) {     // info: Ai.props's answer, once the model is loaded
        if (!pick || !pick.name) {
            aiPick = null; aiModel = ""; aiState = ""; aiQuant = ""; aiRate = NaN; aiLastRate = NaN;
            aiContext = NaN; aiContextSize = NaN; aiHistory = []; aiSpeedTrack = null;
            return;
        }
        const url = pick.port ? "http://127.0.0.1:" + pick.port : base;
        if (pick.name !== aiModel) { aiHistory = []; aiSpeedTrack = null; aiLastRate = NaN; aiQuant = ""; }
        aiPick = { name: pick.name, url: url, state: pick.state, metrics: !!info && info.metrics };
        aiModel = pick.name;
        if (info) { aiQuant = info.quant; if (isFinite(info.contextSize)) aiContextSize = info.contextSize; }
        if (pick.state === "loading") { aiState = "loading"; aiRate = NaN; }
    }
    function readAi() {
        const pick = aiPick;
        if (!pick || pick.state !== "loaded") return;
        const working = aiState === "reading" || aiState === "generating";
        if (working || !pick.metrics) { readAiSlots(pick); return; }
        data.fetch(pick.url + "/metrics", text => {
            if (text === null || !aiPick || aiPick.name !== pick.name) return;
            if (Ai.busy(text)) readAiSlots(pick);
            else takeAiReading(Ai.slots([]));
        });
    }
    function readAiSlots(pick) {
        getJson(pick.url + "/slots", j => {
            if (aiPick && aiPick.name === pick.name && Array.isArray(j)) takeAiReading(Ai.slots(j));
        });
    }
    function takeAiReading(r) {
        aiSpeedTrack = Ai.step(aiSpeedTrack, r, Date.now() / 1000);
        aiState = r.state;
        aiRate = aiSpeedTrack.rate;
        aiLastRate = aiSpeedTrack.last;
        if (isFinite(r.contextSize)) aiContextSize = r.contextSize;
        if (isFinite(r.context)) aiContext = r.context;
    }
    function findAiModel() {
        const tryServer = (i) => {
            const base = aiServer || Ai.SERVERS[i];
            if (!base) { setAiModel(null); return; }
            getJson(base + "/models", j => {
                if (j && Array.isArray(j.data)) {
                    aiServer = base;
                    const pick = Ai.model(j);
                    if (!pick || pick.state !== "loaded") { setAiModel(pick, base); return; }
                    // a loaded model may be asleep (its memory freed): show it only while awake
                    getJson((pick.port ? "http://127.0.0.1:" + pick.port : base) + "/props", p => {
                        const info = Ai.props(p);
                        setAiModel(info.sleeping ? null : pick, base, info);
                    });
                } else if (aiServer) { aiServer = ""; setAiModel(null); }
                else tryServer(i + 1);
            });
        };
        tryServer(0);
    }
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (data.aiTick++ % 5 === 0) data.findAiModel();
            else data.readAi();
        }
    }

    // ---- weather, from the same station as the tray weather widget ----
    property string weatherSource: ""   // "provider|weather|place"; "" without a tray weather station
    property var weather: null          // Weather.parse result: °F, mph; null until known
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exec.connectSource(data.stationCmd) }
    // a new station clears the old one's weather; a late answer for an old station is ignored
    onWeatherSourceChanged: { weather = null; forecastFeed = null; forecastAt = 0; forecastState = ""; }
    function acceptWeather(source, d) {
        if (source !== weatherSource) return;
        const w = Weather.parse(d);
        if (w) weather = w;
    }
    P5Support.DataSource {
        engine: "weather"
        interval: 1800000
        connectedSources: data.weatherSource ? [data.weatherSource] : []
        onNewData: (source, d) => data.acceptWeather(source, d)
    }
    // the forecast card's hours and ten days: asked for only when the card opens (and while it
    // stays open), and kept for 15 minutes
    property var forecastFeed: null
    property real forecastAt: 0         // when forecastFeed arrived (ms)
    property string forecastState: ""   // "", "loading", "ready", "failed", or "none": the station has no such feed
    property var forecast: null         // Weather.parseForecast result
    onForecastFeedChanged: updateForecast()
    function updateForecast() { forecast = forecastFeed ? Weather.parseForecast(forecastFeed, Date.now()) : null; }
    function refreshForecast() {
        updateForecast();       // past hours drop off even when the feed is still fresh
        const source = weatherSource, url = Weather.forecastUrl(source);
        if (!url) { forecastState = "none"; return; }
        if (forecastState === "loading" || forecast && Date.now() - forecastAt < 900000) return;
        forecastState = "loading";
        getJson(url, j => {
            if (source !== weatherSource) return;
            if (Weather.parseForecast(j, Date.now())) { forecastAt = Date.now(); forecastFeed = j; }
            forecastState = forecast ? "ready" : "failed";      // a failed refresh keeps the last good one
        }, 15000);
    }

    // sensors.sh output (its header lists the lines)
    function parseFast(text) {
        const lines = text.split("\n");
        const fields = {};
        lines.forEach(l => { const f = l.trim().split(/\s+/); if (f[0] && f[0] !== "temp") fields[f[0]] = f.slice(1).map(Number); });
        const pick = (key, i, scale) => { const v = fields[key] ? fields[key][i] : NaN; return isFinite(v) ? v * (scale || 1) : NaN; };
        temps = Temps.describe(lines);
        const tctl = temps.find(t => t.key === "k10temp/Tctl" || t.key === "zenpower/Tctl");
        cpuTemp = tctl ? tctl.value : NaN;
        const energy = fields.energy ? { uj: pick("energy", 0), max: pick("energy", 1), at: pick("energy", 2) } : null;
        const watts = Power.watts(cpuEnergy, energy);
        if (!energy || isFinite(watts)) cpuPower = watts;      // two readings that can't be compared keep the last value
        cpuEnergy = energy;
        gpuFanPercent = pick("gpu", 0, 100 / 255);
        gpuPowerCap = pick("gpu", 1, 1e-6);
        gpuMemClockGHz = pick("gpu", 2, 1e-3);
        loadAverage = pick("load", 0);
        loadAverage5 = pick("load", 1);
        loadAverage15 = pick("load", 2);
        threadTotal = pick("load", 3);
        processCount = pick("procs", 0);
        memAvailable = pick("mem", 0, 1024);
        memCached = pick("mem", 1, 1024);
        const game = Game.parse(lines, Date.now() / 1000);
        if (!game || game.name !== gameName) fpsHistory = [];
        gameName = game ? game.name : "";
        gameFps = game ? game.fps : NaN;
        gameFrametime = game ? game.frametime : NaN;
    }

    // "default via 10.0.0.1 dev enp10s0 ...", "--", then "enp10s0  UP  10.0.0.5/24" lines
    function parseAddresses(text) {
        const parts = text.split("\n--\n"), dflt = ((parts[0] || "").match(/\bdev (\S+)/) || [])[1];
        const out = [];
        (parts[1] || "").split("\n").forEach(line => {
            const f = line.trim().split(/\s+/), addr = (f[2] || "").split("/")[0];
            if (!addr || f[0] === "lo") return;
            const name = f[0].split("@")[0];
            if (name === dflt) out.unshift({ name: name, address: addr });
            else if (/^(tailscale|wg|tun|zt)/.test(name)) out.push({ name: name, address: addr });
        });
        addresses = out;
    }

    function parseDisks(text) {
        const seen = {}, out = [];
        text.split("\n").slice(1).forEach(line => {
            const f = line.trim().split(/\s+/);
            if (f.length < 4) return;
            const total = Number(f[1]), used = Number(f[2]), target = f.slice(3).join(" ");
            // the partition's disk: /dev/nvme0n1p2 -> nvme0n1, /dev/sda1 -> sda
            const dev = /^\/dev\/(nvme\d+n\d+|mmcblk\d+|[shv]d[a-z]+)/.exec(f[0]);
            if (!(total > 1e9) || seen[total + ":" + used]) return;   // skip tiny mounts and bind mounts of the same disk
            seen[total + ":" + used] = true;
            const name = target === "/" ? "root" : target.split("/").pop();
            out.push({ name: name, mount: target, used: used, total: total, percent: used / total * 100, disk: dev ? dev[1] : "" });
        });
        disks = out;
    }

    // ---- top processes by CPU, one row per app (Processes.js) ----
    // Watching every process costs about 1% of a core, so it runs in short bursts: on for
    // 3 s (two samples, enough for CPU use), then off; the list refreshes every 10 s.
    property var processes: []  // [{ name, count, cpu (% of the whole CPU), memory (bytes, NaN if unknown) }]
    property var memoryApps: []         // the same, by memory
    readonly property int processRows: 12       // more than any style has room for; each shows what fits
    Process.ProcessDataModel { id: procModel; enabled: false; enabledAttributes: ["name", "usage", "vmRSS", "vmURSS"] }
    readonly property alias processModel: procSorted
    KItemModels.KSortFilterProxyModel {
        id: procSorted
        sourceModel: procModel
        sortColumn: 1
        sortRoleName: "Value"
        sortOrder: Qt.DescendingOrder
    }
    // The raw number, never the display text: that groups digits ("1,002.9 MiB"), differently in
    // each language. CPU is % of one core, memory is KiB; both are 0 when there's nothing to report.
    function processValue(row, column) { return Number(procSorted.data(procSorted.index(row, column), Process.ProcessDataModel.Value)) || 0; }
    function processMemory(row, column) { return processValue(row, column) * 1024 || NaN; }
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
            if (!(data.processValue(0, 1) > 0) && ++tries < 6) {
                restart();
                return;
            }
            const rows = [], n = procSorted.rowCount();
            for (let r = 0; r < n; r++) {
                rows.push({
                    name: procSorted.data(procSorted.index(r, 0), Qt.DisplayRole),
                    cpu: data.processValue(r, 1) / Math.max(1, data.cpuCount),
                    memory: data.processMemory(r, 2),
                    own: data.processValue(r, 3) * 1024
                });
            }
            data.processes = Processes.group(rows, data.processRows);
            data.memoryApps = Processes.group(rows, data.processRows, true);
            procModel.enabled = false;
        }
    }
}
