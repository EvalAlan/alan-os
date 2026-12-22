.pragma library
.import "Fmt.js" as Fmt
// A local AI model served by llama.cpp's llama-server, on its own or as a router of models
// (llama-server --models-preset): which model is up and how fast it writes, from the server's
// /models, /props, /metrics and /slots answers. SystemData.qml does the asking.

// where to look for a server, in order; the first that answers is kept
const SERVERS = ["http://127.0.0.1:8080", "http://127.0.0.1:8081"];

// the model that's up, from /models: { name, port (null: the server itself), state: "loading" | "loaded" },
// or null. A router lists every model it knows with a status; a lone server lists its one model.
function model(json) {
    const d = json && Array.isArray(json.data) ? json.data : [];
    if (!d.length) return null;
    if (!d.some(m => m.status && m.status.value)) return { name: String(d[0].id || "model"), port: null, state: "loaded" };
    const up = d.filter(m => m.status && (m.status.value === "loaded" || m.status.value === "loading"));
    const m = up.find(m => m.status.value === "loaded") || up[0];
    if (!m) return null;
    const args = m.status.args || [], i = args.indexOf("--port"), port = i >= 0 ? parseInt(args[i + 1]) : NaN;
    return { name: String(m.id), port: port > 0 ? port : null, state: m.status.value };
}

// what /props says about the model: { quant ("MXFP4 MoE"; "" if unknown), sleeping,
// metrics (the server answers /metrics), contextSize }
function props(json) {
    const p = json || {}, n = p.default_generation_settings && p.default_generation_settings.n_ctx;
    return { quant: p.model_ftype ? String(p.model_ftype) : "", sleeping: !!p.is_sleeping,
             metrics: !!p.endpoint_metrics, contextSize: n > 0 ? n : NaN };
}

// whether the model is working on a request, from /metrics (plain text)
function busy(text) {
    const m = /^llamacpp:requests_processing\s+(\S+)/m.exec(text || "");
    return !!m && Number(m[1]) > 0;
}

// One reading of /slots: { state: "generating" | "reading" | "idle", decoded: { "<slot>:<task>": tokens },
// context (tokens in use, the busiest slot's), contextSize }
function slots(json) {
    const out = { state: "idle", decoded: {}, context: NaN, contextSize: NaN };
    (Array.isArray(json) ? json : []).forEach(s => {
        if (!(out.contextSize > 0) && s.n_ctx > 0) out.contextSize = s.n_ctx;
        if (!s.is_processing) return;
        const n = (s.next_token && s.next_token[0] && s.next_token[0].n_decoded) || 0;
        if (n > 0) { out.state = "generating"; out.decoded[s.id + ":" + s.id_task] = n; }
        else if (out.state === "idle") out.state = "reading";
        if (!(s.n_prompt_tokens <= out.context)) out.context = s.n_prompt_tokens;
    });
    return out;
}

// The speed, carried from one reading to the next (start with null):
// { at (s), decoded, rate (tokens/s now; NaN when unknown), last (the latest run's average), runTokens, runSeconds }.
// A slot first seen part-way through writing gives no rate yet, rather than a burst or a 0 that never happened.
function step(prev, reading, now) {
    const p = prev || { at: NaN, decoded: {}, rate: NaN, last: NaN, runTokens: 0, runSeconds: 0 };
    const out = { at: now, decoded: reading.decoded, rate: NaN, last: p.last, runTokens: p.runTokens, runSeconds: p.runSeconds };
    if (reading.state !== "generating") {
        out.rate = reading.state === "idle" ? 0 : NaN;
        out.runTokens = 0; out.runSeconds = 0;
        return out;
    }
    const dt = now - p.at;
    let tokens = 0, known = false;
    for (const k in reading.decoded) {
        if (p.decoded[k] !== undefined && reading.decoded[k] >= p.decoded[k]) { tokens += reading.decoded[k] - p.decoded[k]; known = true; }
    }
    if (known && dt > 0) {
        out.rate = tokens / dt;
        out.runTokens += tokens; out.runSeconds += dt;
        out.last = out.runTokens / out.runSeconds;
    }
    return out;
}

// "gpt-oss-20b" from a path-like or long id, shortened to fit a caption
function shortName(name) {
    const n = String(name || "").split("/").pop().replace(/\.gguf$/i, "");
    return n.length > 40 ? n.slice(0, 39) + "…" : n;
}

// "673 / 64k" tokens of context in use; "" if unknown
function context(used, size) {
    if (!(size > 0)) return "";
    const k = v => v >= 1024 ? Math.round(v / 1024) + "k" : String(Math.round(v));
    return (used >= 0 ? k(used) : "0") + " / " + k(size);
}

// What sits beside the GPU's numbers: a game's frame rate, or else the local model's speed; null
// when neither runs. { value, unit, sub, title, quant, ctx, history, note }, value and note already
// formatted; title is the game or model, quant and ctx a model's details ("" for a game).
function spotlight(sys) {
    const fmt = Fmt;
    if (!sys) return null;
    if (sys.gaming) return {
        value: fmt.num(sys.gameFps), unit: "fps", sub: fmt.num(sys.gameFrametime, 1) + " ms",
        title: sys.gameName, quant: "", ctx: "", history: sys.fpsHistory || [], note: "low " + fmt.num(fmt.lowest(sys.fpsHistory))
    };
    if (!sys.aiRunning) return null;
    const h = sys.aiHistory || [], peak = h.length ? Math.max.apply(null, h) : NaN;
    const sub = { loading: "loading", reading: "reading prompt", generating: "writing",
                  idle: fmt.known(sys.aiSpeed) ? "idle · last run" : "idle" }[sys.aiState] || "";
    const title = shortName(sys.aiModel), quant = sys.aiQuant || "", used = context(sys.aiContext, sys.aiContextSize);
    const ctx = used && "ctx " + used;
    return {
        value: fmt.num(sys.aiSpeed), unit: "tok/s", sub: sub,
        title: title, quant: quant, ctx: ctx,
        history: h, note: "peak " + fmt.num(peak > 0 ? peak : NaN)
    };
}
