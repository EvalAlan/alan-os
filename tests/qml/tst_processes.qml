import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Processes.js" as Processes

// Grouping processes into apps. Run via tests/test_sysdisplay_qml.sh
QtObject {
    function eq(name, got, want) { const g = JSON.stringify(got), w = JSON.stringify(want); console.warn((g === w ? "PASS " : "FAIL ") + name + ": got " + g + " want " + w); }
    Component.onCompleted: {
        eq("plain name", Processes.appName("kwin_wayland"), "kwin_wayland");
        eq("command line trimmed", Processes.appName("brave --type=zygote --crashpad-handler-pid=5"), "brave");
        eq("path trimmed", Processes.appName("/usr/lib/foo/bar -x"), "bar");
        eq("spaces and dashes kept", [Processes.appName("Web Content"), Processes.appName("herdr-app"), Processes.appName("GPU - main")], ["Web Content", "herdr-app", "GPU - main"]);
        const rows = [
            { name: "brave", cpu: 1, memory: 300, own: 200 }, { name: "kwin", cpu: 1.2, memory: 90, own: 50 },
            { name: "brave --type=zygote", cpu: NaN, memory: 110, own: 10 }, { name: "brave", cpu: 0.5, memory: 150, own: 100 },
            { name: "idle-big", cpu: NaN, memory: 900, own: 900 }, { name: "idle-small", cpu: NaN, memory: 5, own: 5 },
            { name: "", cpu: 9, memory: 1, own: 1 }, { name: "kthread", cpu: NaN, memory: NaN, own: NaN }];
        const got = Processes.group(rows, 10);
        eq("busiest app first, then the most memory", got.map(a => a.name), ["brave", "kwin", "idle-big", "idle-small", "kthread"]);
        eq("shared memory counted once", got[0], { name: "brave", count: 3, cpu: 1.5, memory: 410 });
        eq("one process keeps its own size", got[1].memory, 90);
        eq("unknown memory", isNaN(got[4].memory), true);
        eq("by memory", Processes.group(rows, 3, true).map(a => a.name), ["idle-big", "brave", "kwin"]);
        eq("limit", Processes.group(rows, 2).length, 2);
        eq("names like object members", Processes.group([{ name: "constructor", cpu: 1, memory: 1, own: 1 }], 5)[0].count, 1);
        Qt.quit();
    }
}
