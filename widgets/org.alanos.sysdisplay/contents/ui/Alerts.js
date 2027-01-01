.pragma library
// When to tell the user that a part stays too hot or a drive is nearly full. Each thing is told
// once, and again only after it has been fine for a while.

const HOT_SECONDS = 60;         // a short spike is normal
const CALM_SECONDS = 300;       // below its amber limit this long, before it may be told again
const FULL = 95, ROOM = 92;     // percent used
// motherboard sensors don't say what they measure, so their limits are guesses: shown, not announced
const GUESSED = ["board", "other"];

// One step: state (start with {}), temps (Temps.describe), disks (SystemData.disks), now (s), to
// { state, alerts: [{ title, body, urgent }] }.
function step(state, temps, disks, now) {
    const out = {}, alerts = [];
    (temps || []).filter(t => !GUESSED.includes(t.kind)).forEach(t => {
        const id = "temp " + t.key + " " + t.name, s = Object.assign({ since: null, told: false, calm: null }, state[id]);
        s.since = t.value >= t.hot ? (s.since === null ? now : s.since) : null;
        s.calm = t.value < t.warn ? (s.calm === null ? now : s.calm) : null;
        if (s.told && s.calm !== null && now - s.calm >= CALM_SECONDS) s.told = false;
        if (!s.told && s.since !== null && now - s.since >= HOT_SECONDS) {
            s.told = true;
            alerts.push({ title: t.name + " is too hot", urgent: true,
                          body: Math.round(t.value) + "°C for over a minute. Check that the fans are running and nothing blocks the air." });
        }
        out[id] = s;
    });
    (disks || []).forEach(d => {
        const id = "disk " + d.mount;
        let told = !!(state[id] && state[id].told);
        if (d.percent < ROOM) told = false;
        if (!told && d.percent >= FULL) {
            told = true;
            alerts.push({ title: d.name + " is nearly full", urgent: false,
                          body: Math.floor(d.percent) + "% used. Click the drive on the System Display to see what takes the space." });
        }
        out[id] = { told: told };
    });
    return { state: out, alerts: alerts };
}

function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }

// the shell command that shows one
function command(a) {
    return "notify-send -a Alan-OS -i " + (a.urgent ? "temperature-warm -u critical" : "drive-harddisk -u normal") + " -- " + quote(a.title) + " " + quote(a.body);
}
