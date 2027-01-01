.pragma library
// Friendly names and heat limits for the kernel's temperature sensors (hwmon).

// [amber from, red from] in °C, by what the sensor measures
const LIMITS = {
    cpu: [75, 90], gpu: [75, 90], ram: [55, 70], ssd: [60, 70], hdd: [45, 55],
    chipset: [70, 85], network: [70, 85], board: [55, 70], other: [70, 85]
};
const ORDER = ["cpu", "gpu", "ram", "ssd", "hdd", "chipset", "network", "other", "board"];

function limits(kind) { return LIMITS[kind] || LIMITS.other; }

// What one sensor is: { kind, name, rank } (rank orders sensors within a kind), or null to leave it out.
function classify(chip, label) {
    if (/^(k10temp|zenpower|coretemp)$/.test(chip)) {
        if (label === "Tctl" || /^Package/.test(label)) return { kind: "cpu", name: "CPU", rank: 0 };
        if (/^Tccd\d+$/.test(label)) return { kind: "cpu", name: "CPU die", rank: 1 };
        return null;   // Tdie repeats Tctl; coretemp's per-core values would crowd the strip
    }
    if (chip === "amdgpu") {
        const names = { edge: ["GPU", 0], junction: ["GPU hotspot", 1], mem: ["VRAM", 2] };
        return names[label] ? { kind: "gpu", name: names[label][0], rank: names[label][1] } : null;
    }
    if (chip === "nvme") return { kind: "ssd", name: "NVMe", rank: 0 };
    if (chip === "drivetemp")   // SATA drives, labelled ssd or hdd by sensors.sh
        return label === "hdd" ? { kind: "hdd", name: "HDD", rank: 0 } : { kind: "ssd", name: "SATA SSD", rank: 1 };
    if (chip === "spd5118" || /^jc42/.test(chip)) return { kind: "ram", name: "RAM", rank: 0 };
    if (/^prom\d+/.test(chip)) return { kind: "chipset", name: "Chipset", rank: 0 };   // AMD Promontory
    if (/^(r8169|igc|igb|e1000e|atlantic|tg3|ixgbe|bnxt)/.test(chip)) return { kind: "network", name: "Network", rank: 0 };
    if (/^(iwlwifi|mt7\d|ath1\d)/.test(chip)) return { kind: "network", name: "Wi-Fi", rank: 1 };
    if (/^(gigabyte_wmi|asus_wmi_sensors|asus_ec_sensors|nct\d|it8\d)/.test(chip))
        // these BIOSes don't say what each sensor measures, so unlabelled ones are numbered
        return { kind: "board", name: /^temp\d+$/.test(label) ? "" : label, rank: 0 };
    if (chip === "acpitz") return null;   // the firmware's estimate, often below room temperature
    return { kind: "other", name: chip.split(/[_-]/)[0], rank: 0 };
}

// One-line status from describe()'s list, naming the sensor furthest past its limit:
// { level: "unknown" | "normal" | "warm" | "hot", text }
function status(temps) {
    if (!temps || !temps.length) return { level: "unknown", text: "● temps unknown" };
    let worst = null, worstLevel = 0;
    temps.forEach(t => {
        const level = t.value >= t.hot ? 2 : t.value >= t.warn ? 1 : 0;
        const over = t.value - (level === 2 ? t.hot : t.warn);
        if (level > worstLevel || (level && level === worstLevel && over > worst.over)) { worst = { t: t, over: over }; worstLevel = level; }
    });
    if (!worstLevel) return { level: "normal", text: "● all temps normal" };
    const t = worst.t;
    return { level: worstLevel === 2 ? "hot" : "warm", text: "● " + (t.kind === "board" && /^\d+$/.test(t.name) ? "board sensor " : "") + t.name + " " + (worstLevel === 2 ? "hot" : "warm") + " " + Math.round(t.value) + "°C" };
}

// Gigabyte boards report the CPU's temperature again as their third, unlabelled sensor, where the
// board's lower limits would call a busy CPU hot. Only while it agrees with the CPU's own sensor:
// on a board where it measures something else, it stays.
function repeatsCpu(t, cpu) {
    return t.key === "gigabyte_wmi/temp3" && !!cpu && Math.abs(t.value - cpu.value) <= 10;
}

// "temp <chip> <label> <millidegrees>" lines from sensors.sh, to
// [{ key, kind, name, value (°C), warn, hot, disk ("nvme0n1", "sda"; "" if not a drive) }] in display order. Several sensors with one name
// are numbered ("NVMe 1", "NVMe 2"); motherboard sensors are named by number when unlabelled.
function describe(lines) {
    const found = [];
    lines.forEach((line, i) => {
        const f = line.trim().split(/\s+/);
        if (f[0] !== "temp" || f.length < 4) return;
        const value = parseInt(f[3]) / 1000;
        // unplugged motherboard sensors read 0, −55 or 127
        if (!(value > 0 && value < 125)) return;
        const c = classify(f[1], f[2].replace(/_/g, " "));
        if (!c) return;
        found.push({ key: f[1] + "/" + f[2], kind: c.kind, name: c.name, rank: c.rank, value: value, seq: i, disk: f[4] || "" });
    });
    found.sort((a, b) => ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind) || a.rank - b.rank || a.seq - b.seq);
    const total = {}, seen = {};
    found.forEach(t => { total[t.kind + t.name] = (total[t.kind + t.name] || 0) + 1; });
    const cpu = found.find(t => t.kind === "cpu" && t.rank === 0);
    return found.map(t => {
        const id = t.kind + t.name, n = seen[id] = (seen[id] || 0) + 1;
        const name = t.kind === "board" && !t.name ? String(n) : total[id] > 1 ? t.name + " " + n : t.name;
        const lim = limits(t.kind);
        return { key: t.key, kind: t.kind, name: name, value: t.value, warn: lim[0], hot: lim[1], disk: t.disk };
    }).filter(t => !repeatsCpu(t, cpu));   // last, so the other board sensors keep their numbers
}
