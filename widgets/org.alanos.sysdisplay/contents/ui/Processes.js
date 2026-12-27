.pragma library
// Top processes, one row per app: a browser's many processes count as one.

// "brave --type=zygote --crashpad…" → "brave"; "/usr/lib/foo/bar --x" → "bar"
function appName(name) {
    const n = String(name || "").split(/\s+--?[A-Za-z]/)[0].trim();
    return n[0] === "/" ? n.split("/").pop() || n : n;
}

// rows: [{ name, cpu, memory, own }], one per process: CPU, resident memory and
// the part of it no other process shares, in bytes (NaN if unknown).
// → the busiest apps first, then those holding the most memory (byMemory: only by memory): [{ name, count, cpu, memory }].
// An app's memory is every process's own part plus the largest shared part, counted once: adding up
// the resident sizes would count a browser's shared libraries dozens of times.
function group(rows, limit, byMemory) {
    const apps = {};
    rows.forEach(r => {
        const name = appName(r.name);
        if (!name) return;
        const a = apps["=" + name] || (apps["=" + name] = { name: name, count: 0, cpu: 0, own: 0, shared: 0, known: false });
        a.count++;
        if (isFinite(r.cpu)) a.cpu += r.cpu;
        if (!isFinite(r.memory)) return;
        a.known = true;
        const own = isFinite(r.own) ? Math.min(r.own, r.memory) : r.memory;
        a.own += own;
        a.shared = Math.max(a.shared, r.memory - own);
    });
    const size = a => a.known ? a.own + a.shared : -1;
    return Object.keys(apps).map(k => apps[k])
        .sort((a, b) => byMemory ? size(b) - size(a) || b.cpu - a.cpu : b.cpu - a.cpu || size(b) - size(a))
        .slice(0, limit)
        .map(a => ({ name: a.name, count: a.count, cpu: a.cpu, memory: a.known ? a.own + a.shared : NaN }));
}
