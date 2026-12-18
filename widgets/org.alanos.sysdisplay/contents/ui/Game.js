.pragma library
// The game running with MangoHud's log on, from sensors.sh's game, gamehead and gamerow lines.

// A log not written for this long means the game has closed (MangoHud writes every second).
const STALE_SECONDS = 5;

// { name, fps, frametime (ms) }, or null when no game is running
function parse(lines, nowSeconds) {
    let name = "", modified = NaN, head = [], row = [];
    lines.forEach(line => {
        const i = line.indexOf(" "), key = i < 0 ? line : line.slice(0, i), rest = i < 0 ? "" : line.slice(i + 1).trim();
        if (key === "game") {
            const f = rest.split(" ");
            name = f[0].replace(/_/g, " ").replace(/\.exe$/i, "");
            modified = Number(f[1]);
        } else if (key === "gamehead") head = rest.split(",");
        else if (key === "gamerow") row = rest.split(",").map(Number);
    });
    if (!name || !(nowSeconds - modified <= STALE_SECONDS) || head.length !== row.length) return null;
    const fps = row[head.indexOf("fps")], frametime = row[head.indexOf("frametime")];
    if (!(fps >= 0)) return null;
    return { name: name, fps: fps, frametime: frametime >= 0 ? frametime : NaN };
}
