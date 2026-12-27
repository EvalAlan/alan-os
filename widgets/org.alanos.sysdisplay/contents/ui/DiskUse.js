.pragma library
// Browsing one drive's folder sizes, from diskuse.py's { mount, at, took, used, folders: [[path, bytes]] }.

function parent(path) { return path.slice(0, path.lastIndexOf("/")) || "/"; }
function name(path) { return path === "/" ? "/" : path.slice(path.lastIndexOf("/") + 1); }

// → { mount, at, took, used, size: { path: bytes }, inside: { path: [paths, largest first] } }, or null
function index(result) {
    if (!result || !result.mount || !result.folders || !result.folders.length) return null;
    const size = {}, inside = {};
    result.folders.forEach(f => { size["=" + f[0]] = f[1]; });
    result.folders.forEach(f => {
        if (f[0] === result.mount) return;
        const up = "=" + parent(f[0]);
        (inside[up] = inside[up] || []).push(f[0]);
    });
    Object.keys(inside).forEach(k => inside[k].sort((a, b) => size["=" + b] - size["=" + a]));
    return { mount: result.mount, at: result.at, took: result.took, used: result.used, size: size, inside: inside };
}
function sizeOf(use, path) { const s = use ? use.size["=" + path] : undefined; return s === undefined ? NaN : s; }
function has(use, path) { return !!use && use.size["=" + path] !== undefined; }

// Where to open: down past folders that are nearly all one folder (/ → /home → /home/sam)
function start(use) {
    let at = use.mount;
    for (;;) {
        const inner = use.inside["=" + at] || [];
        if (!inner.length || sizeOf(use, inner[0]) < 0.9 * sizeOf(use, at)) return at;
        at = inner[0];
    }
}

// The rows for one folder: [{ name, path ("" for the rest), size, share (0–100 of the folder), more }]
// more: it can be opened. What's left over (loose files, small folders) is one last row.
function rows(use, path, limit) {
    if (!has(use, path)) return [];
    const total = sizeOf(use, path) || 1, inner = use.inside["=" + path] || [];
    const row = (n, p, s, more) => ({ name: n, path: p, size: s, share: Math.max(0, Math.min(100, s / total * 100)), more: more });
    const out = inner.slice(0, limit).map(p => row(name(p), p, sizeOf(use, p), !!(use.inside["=" + p] || []).length));
    const rest = total - out.reduce((sum, r) => sum + r.size, 0);
    if (rest > total * 0.001) out.push(row(out.length ? "everything else" : "files in this folder", "", rest, false));
    return out;
}

// The way back up: [{ name, path }] from the drive's mount to path
function trail(use, path) {
    const out = [];
    for (let p = path; ; p = parent(p)) {
        out.unshift({ name: name(p), path: p });
        if (p === use.mount || p === "/") return out;
    }
}

function age(at, now) {
    const m = Math.floor((now - at) / 60);
    return m < 2 ? "just now" : m < 60 ? m + " min ago" : m < 1440 ? Math.floor(m / 60) + " h ago" : Math.floor(m / 1440) + " d ago";
}
// Worth measuring again: after an hour, or a day for a drive that takes long (a big hard drive)
function stale(use, now) { return !use || now - use.at > (use.took > 20 ? 86400 : 3600); }
