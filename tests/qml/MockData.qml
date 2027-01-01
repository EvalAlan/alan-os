import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/DiskUse.js" as DiskUse
import "../../widgets/org.alanos.sysdisplay/contents/ui/LongHistory.js" as LongHistory
// Fake SystemData for style tests and previews: busy = a game-like load, otherwise an idle desktop.
QtObject {
    property bool busy: false
    property bool gaming: false
    function hist(base, amp, n, seed) { const o = []; for (let i = 0; i < (n || 90); i++) o.push(Math.max(0, base + amp * Math.sin(i / 5 + (seed||0)) + amp * 0.6 * Math.sin(i / 1.7 + 2*(seed||0)))); return o; }
    property int cpuCount: 16
    property real cpuUsage: busy ? 47 : 2
    property real cpuFreqGHz: busy ? 5.1 : 4.3
    property real cpuTemp: busy ? 78 : 40
    property real cpuPower: busy ? 82 : 31
    readonly property real totalPower: cpuPower + gpuPower
    property real loadAverage: busy ? 6.1 : 0.5
    property real loadAverage5: 0.64
    property real loadAverage15: 0.46
    property real threadTotal: 3407
    property real processCount: 580
    property var cores: busy ? [72,40,95,33,51,60,22,88,45,30,64,12,70,41,35,58] : [1,0,3,0,1,2,0,0,5,1,0,0,2,0,1,0]
    property real gpuUsage: busy ? 96 : 6
    property real gpuTemp: busy ? 71 : 41
    property real gpuJunction: busy ? 88 : 42
    property real gpuMemTemp: 47
    property real gpuFan: busy ? 1450 : 0
    property real gpuPower: busy ? 291 : 48
    property real gpuClockGHz: busy ? 2.9 : 1.5
    property real vramUsed: busy ? 11.2e9 : 5.4e9
    property real vramTotal: 17.1e9
    property real gpuFanPercent: busy ? 42 : 0
    property real gpuPowerCap: 304
    property real gpuMemClockGHz: 1.26
    property real memUsed: busy ? 19.5e9 : 12.1e9
    property real memTotal: 33.2e9
    readonly property real memPercent: memUsed / memTotal * 100
    property real swapUsed: 195e6
    property real swapTotal: 33.2e9
    property real memAvailable: 21e9
    property real memCached: 17.8e9
    property var temps: [
        { key: "a", kind: "cpu", name: "CPU", value: cpuTemp, warn: 75, hot: 90 },
        { key: "b", kind: "cpudie", name: "CPU die", value: 31, warn: 75, hot: 90 },
        { key: "c", kind: "gpu", name: "GPU", value: gpuTemp, warn: 75, hot: 90 },
        { key: "d", kind: "gpuj", name: "GPU hotspot", value: gpuJunction, warn: 85, hot: 100 },
        { key: "e", kind: "vram", name: "VRAM", value: 46, warn: 85, hot: 100 },
        { key: "f", kind: "ssd", name: "NVMe", value: 42, warn: 70, hot: 80, disk: "nvme0n1" },
        { key: "g", kind: "sata", name: "SATA SSD", value: 26, warn: 55, hot: 65, disk: "sda" },
        { key: "h", kind: "hdd", name: "HDD", value: 29, warn: 50, hot: 60, disk: "sdb" },
        { key: "i", kind: "chip", name: "Chipset", value: 36, warn: 75, hot: 90 },
        { key: "j", kind: "net", name: "Network", value: 32, warn: 75, hot: 90 },
        { key: "k1", kind: "board", name: "b1", value: 24, warn: 60, hot: 80 },
        { key: "k2", kind: "board", name: "b2", value: 29, warn: 60, hot: 80 },
        { key: "k3", kind: "board", name: "b3", value: 40, warn: 60, hot: 80 },
        { key: "k4", kind: "board", name: "b4", value: 29, warn: 60, hot: 80 },
        { key: "k5", kind: "board", name: "b5", value: 28, warn: 60, hot: 80 },
        { key: "k6", kind: "board", name: "b6", value: 30, warn: 60, hot: 80 }]
    readonly property var boardTemps: temps.filter(t => t.kind === "board")
    readonly property var partTemps: temps.filter(t => t.kind !== "board")
    property real netDown: busy ? 4.2e6 : 2100
    property real netUp: busy ? 310e3 : 1100
    property real diskRead: busy ? 85e6 : 8000
    property real diskWrite: 144000
    property string gameName: gaming ? "Test Game" : ""
    property real gameFps: 118
    property real gameFrametime: 8.5
    property var fpsHistory: gaming ? hist(118, 5, 90, 3).map((v, i) => Math.min(144, i > 55 && i < 62 ? v - 38 + Math.abs(i - 58) * 8 : v)) : []
    property bool ai: false             // a local model is up
    property string aiModel: ai ? "gpt-oss-20b" : ""
    readonly property bool aiRunning: aiModel !== ""
    property string aiState: "generating"
    property string aiQuant: "MXFP4 MoE"
    property real aiRate: 97
    property real aiLastRate: 95
    readonly property real aiSpeed: aiState === "generating" && isFinite(aiRate) ? aiRate : aiLastRate
    property real aiContext: 673
    property real aiContextSize: 65536
    property var aiHistory: ai ? hist(0, 0, 50).concat(hist(96, 3, 25, 2), hist(0, 0, 5), hist(95, 2, 10, 4)) : []
    property var addresses: [{ name: "enp10s0", address: "192.168.1.20" }, { name: "tailscale0", address: "100.64.0.7" }]
    property string hostname: "venus"
    property string osName: "CachyOS"
    property string kernel: "7.3.9-2-cachyos"
    property string plasmaVersion: "6.8.4"
    property real uptime: 12420
    property var disks: [
        { name: "root", mount: "/", used: 482e9, total: 996e9, percent: 48.4, disk: "nvme0n1" },
        { name: "ssd2", mount: "/mnt/ssd2", used: 390e9, total: 491e9, percent: 79.4, disk: "sda" },
        { name: "data", mount: "/mnt/data", used: 5.2e12, total: 9.9e12, percent: 52.5, disk: "sdb" }]
    function diskTemp(disk) { return disk ? temps.find(t => t.disk === disk) || null : null; }
    // folder sizes for the Storage card: root measured an hour ago, the others not yet
    property var measuring: ({})
    property var useAsks: []
    function openDiskUse(mount) { useAsks = useAsks.concat(["open " + mount]); }
    function measureDisk(mount) { useAsks = useAsks.concat(["measure " + mount]); }
    property var diskUse: ({ "/": DiskUse.index({ mount: "/", at: Date.now() / 1000 - 3700, took: 3, used: 482e9, folders: [
        ["/", 500e9], ["/home", 470e9], ["/home/sam", 469e9], ["/home/sam/Games", 210e9], ["/home/sam/Games/Space Game", 120e9], ["/home/sam/Games/Racing", 60e9],
        ["/home/sam/Videos", 95e9], ["/home/sam/models", 70e9], ["/home/sam/.local", 40e9], ["/home/sam/Pictures", 22e9], ["/home/sam/Music", 12e9],
        ["/home/sam/Documents", 6e9], ["/home/sam/.cache", 5e9], ["/home/sam/Projects", 4e9], ["/home/sam/.config", 2e9], ["/home/sam/Downloads", 1e9], ["/usr", 18e9], ["/var", 9e9]] }) })
    function diskIo(disk) { return { nvme0n1: { read: busy ? 85e6 : 8000, write: 144000 }, sda: { read: 0, write: 0 }, sdb: { read: 0, write: 0 } }[disk] || null; }
    property var cpuHistory: busy ? hist(45, 12, 90, 1) : hist(2, 0.8, 90, 1)
    property var gpuHistory: busy ? hist(90, 5, 90, 2).map(v => Math.min(100, v)) : hist(5, 1.5, 90, 2)
    property var memHistory: busy ? hist(58, 1, 90) : hist(36.5, 0.2, 90)
    property var downHistory: busy ? hist(3e6, 1.5e6, 90, 4) : hist(1500, 1500, 90, 4)
    property var upHistory: busy ? hist(250e3, 80e3, 90, 5) : hist(900, 500, 90, 5)
    property var cpuTempHistory: busy ? hist(76, 3, 90, 6) : hist(40, 1, 90, 6)
    property var gpuTempHistory: busy ? hist(86, 2, 90, 7) : hist(42, 0.5, 90, 7)
    property var ssdTempHistory: hist(42, 0.4, 90, 8)
    readonly property var memoryApps: processes.slice().sort((a, b) => b.memory - a.memory)
    // two hours of history
    property int longTick: 1
    property var longHistory: {
        const h = LongHistory.create(), now = Date.now() / 1000, wave = (i, base, amp, k) => Math.max(0, base + amp * Math.sin(i / k) + amp * 0.5 * Math.sin(i / k * 3.7));
        for (let i = 0; i < 720; i++) LongHistory.feed(h, Object.assign(LongHistory.sensors(temps.map((t, k) => ({ kind: t.kind, name: t.name, value: t.value + 4 * Math.sin(i / (20 + k * 3)) }))), { cpu: wave(i, 30, 15, 40), cpuTemp: wave(i, 60, 10, 45), cpuPower: wave(i, 60, 20, 50), gpu: wave(i, 60, 25, 70), gpuTemp: wave(i, 70, 10, 75), gpuPower: wave(i, 170, 70, 70),
            memory: wave(i, 50, 5, 90), swap: 2, down: wave(i, 2e6, 1.8e6, 30), up: wave(i, 2e5, 1.5e5, 25) }), now - 7200 + i * 10);
        return h;
    }
    readonly property var quiet: ["Xwayland", "kded6", "pipewire", "wireplumber", "ghostty", "krunner", "syncthing"].map((n, i) => ({ name: n, cpu: 0, memory: (160 - i * 18) * 1e6 }))
    property var processes: (busy
        ? [{ name: "game.exe", cpu: 38.2, memory: 9.1e9 }, { name: "kwin_wayland", cpu: 2.1, memory: 540e6 }, { name: "brave", count: 22, cpu: 1.4, memory: 690e6 }, { name: "steamwebhelper", cpu: 0.6, memory: 480e6 }, { name: "plasmashell", cpu: 0.4, memory: 410e6 }]
        : [{ name: "brave", count: 22, cpu: 0.4, memory: 695e6 }, { name: "kwin_wayland", cpu: 0.3, memory: 540e6 }, { name: "beepertexts", count: 6, cpu: 0.1, memory: 425e6 }, { name: "herdr-app", cpu: 0.1, memory: 181e6 }, { name: "steamwebhelper", cpu: 0.1, memory: 491e6 }]).concat(quiet)
    property string forecastState: "ready"
    property int forecastAsks: 0
    function refreshForecast() { forecastAsks++; }
    property var forecast: ({
        hours: Array.from({ length: 24 }, (_, i) => ({ hour: (i + 9) % 24, temp: Math.round(36 + 6 * Math.sin(i / 4)), icon: i < 9 ? "weather-clouds" : "weather-few-clouds-night", summary: "Light Cloud", rain: i > 14 && i < 20 ? 55 : 5 })),
        days: ["Today", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun", "Mon", "Tue"].map((d, i) => ({ day: d, icon: i % 3 ? "weather-clouds" : "weather-snow", summary: i % 3 ? "Light Cloud" : "Heavy Snow Shower", high: 40 - i, low: 30 - i, rain: i % 3 ? 5 : 60 })) })
    property var weather: ({ place: "Springfield", temp: 32, condition: "thick cloud", icon: "weather-overcast", high: 43, low: 36, wind: "8 mph SSW",
        days: [{ day: "Sun", icon: "weather-showers-scattered", high: 43, low: 36 }, { day: "Mon", icon: "weather-clouds", high: 39, low: 32 }, { day: "Tue", icon: "weather-clear", high: 46, low: 45 }] })
}
