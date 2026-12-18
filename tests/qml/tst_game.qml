import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Game.js" as Game

// Run via tests/test_sysdisplay_qml.sh (prints PASS or FAIL lines)
QtObject {
    function eq(name, got, want) {
        got = JSON.stringify(got); want = JSON.stringify(want);
        console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + got + " want " + want);
    }
    // what sensors.sh printed for a MangoHud 0.8 log
    readonly property string head: "gamehead fps,frametime,cpu_load,cpu_power,gpu_load,cpu_temp,gpu_temp,gpu_core_clock,gpu_mem_clock,gpu_vram_used,gpu_power,ram_used,swap_used,process_rss,cpu_mhz,elapsed"
    readonly property string row: "gamerow 143.579,6.9648,3.16056,0,7,41,41,1340,1258,2.73047,47,6.81427,0.00193787,0,4839,7501206798"
    Component.onCompleted: {
        eq("running game", Game.parse(["load 1 2 3 4", "game World_of_Warcraft 1000", head, row], 1003), { name: "World of Warcraft", fps: 143.579, frametime: 6.9648 });
        eq(".exe dropped", Game.parse(["game Wow.exe 1000", head, row], 1000).name, "Wow");
        eq("stale log is no game", Game.parse(["game Wow 1000", head, row], 1006), null);
        eq("no log is no game", Game.parse(["load 1 2 3 4"], 1000), null);
        eq("half-written row is no game", Game.parse(["game Wow 1000", head, "gamerow 143.5,6.9"], 1000), null);
        eq("header without fps is no game", Game.parse(["game Wow 1000", "gamehead a,b", "gamerow 1,2"], 1000), null);
        eq("empty log is no game", Game.parse(["game Wow 1000", "gamehead ", "gamerow "], 1000), null);
    }
}
