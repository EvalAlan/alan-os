import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Game.js" as Game

// Run via tests/test_sysdisplay_qml.sh (prints PASS or FAIL lines)
QtObject {
    function eq(name, got, want) {
        got = JSON.stringify(got); want = JSON.stringify(want);
        console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + got + " want " + want);
    }
    Component.onCompleted: {
        eq("full-screen window drawing", Game.parse(["load 1 2 3 4", "framerate 1000.0 144.0 World of Warcraft"], 1002), { name: "World of Warcraft", fps: 144, frametime: 1000 / 144 });
        eq("stale report is no game", Game.parse(["framerate 1000.0 144.0 Wow"], 1005), null);
        eq("no report is no game", Game.parse(["load 1 2 3 4"], 1000), null);
        eq("zero fps is no game", Game.parse(["framerate 1000.0 0.0 Wow"], 1000), null);
        eq("garbage is no game", Game.parse(["framerate x y"], 1000), null);
        eq("untitled window named", Game.parse(["framerate 1000.0 60.0"], 1000).name, "Full screen");
        eq("long title shortened", Game.parse(["framerate 1000.0 60.0 " + "x".repeat(60)], 1000).name.length, 40);
    }
}
