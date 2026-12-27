.pragma library
// The last 24 hours of each reading, for the detail cards: one point every 10 s (the average and
// the highest of its seconds), kept in memory only, so it begins when the display starts.
const STEP = 10, KEEP = 86400;

function create() { return { points: [], from: 0, sum: {}, n: {}, top: {} }; }

// every temperature sensor under its own name, which Temps.js numbers when parts are alike
// (two NVMe drives share a chip name): { "temp:cpu/CPU": 41, … }
function sensorKey(t) { return "temp:" + t.kind + "/" + t.name; }
function sensors(temps) {
    const out = {};
    temps.forEach(t => { if (t.value > 0) out[sensorKey(t)] = t.value; });
    return out;
}

// sample: { key: number }, once a second; unknown readings (NaN) are left out. now: Unix s.
// → true when a new point was added
function feed(store, sample, now) {
    if (!store.from) store.from = now;
    let added = false;
    if (now - store.from >= STEP || now < store.from) {
        const avg = {};
        for (const k in store.n) avg[k] = store.sum[k] / store.n[k];
        store.points.push({ t: store.from, avg: avg, top: store.top });
        store.sum = {}; store.n = {}; store.top = {}; store.from = now;
        let old = 0;
        while (old < store.points.length && store.points[old].t < now - KEEP) old++;
        if (old) store.points.splice(0, old);
        added = true;
    }
    for (const k in sample) {
        const v = sample[k];
        if (typeof v !== "number" || !isFinite(v)) continue;
        store.sum[k] = (store.sum[k] || 0) + v;
        store.n[k] = (store.n[k] || 0) + 1;
        store.top[k] = store.top[k] === undefined ? v : Math.max(store.top[k], v);
    }
    return added;
}

// One reading over the last `seconds`: { values (at most `buckets`, evenly spaced in time, 0 where
// nothing was read), peak, average, since (Unix s of the first value) }
function read(store, key, seconds, buckets, now) {
    const p = store.points.filter(x => x.t >= now - seconds && x.t <= now);
    if (p.length < 2) return { values: [], peak: NaN, average: NaN, since: NaN };
    const since = p[0].t, span = p[p.length - 1].t - since + STEP;
    const n = Math.max(2, Math.min(buckets, Math.floor(span / STEP)));
    const sum = new Array(n).fill(0), count = new Array(n).fill(0);
    let peak = NaN, total = 0, known = 0;
    p.forEach(x => {
        const v = x.avg[key];
        if (v === undefined) return;
        const i = Math.min(n - 1, Math.floor((x.t - since) / span * n));
        sum[i] += v; count[i]++; total += v; known++;
        if (!(x.top[key] <= peak)) peak = x.top[key];
    });
    return { values: sum.map((v, i) => count[i] ? v / count[i] : 0), peak: peak, average: known ? total / known : NaN, since: since };
}
