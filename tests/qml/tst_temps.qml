import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Temps.js" as Temps
import "../../widgets/org.alanos.sysdisplay/contents/ui/Fmt.js" as Fmt

// Run via tests/test_sysdisplay_qml.sh (prints PASS or FAIL lines)
QtObject {
    function eq(name, got, want) {
        got = JSON.stringify(got); want = JSON.stringify(want);
        console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + got + " want " + want);
    }
    // what sensors.sh printed on Venus
    readonly property var venus: [
        "temp acpitz temp1 16800",
        "temp nvme Composite 41850",
        "temp k10temp Tctl 38125",
        "temp k10temp Tccd1 31250",
        "temp gigabyte_wmi temp1 24000",
        "temp gigabyte_wmi temp2 29000",
        "temp gigabyte_wmi temp3 37000",
        "temp prom21_xhci temp1 35608",
        "temp r8169_0_a00:00 temp1 31500",
        "temp amdgpu edge 41000",
        "temp amdgpu junction 42000",
        "temp amdgpu mem 46000",
        "gpu 0 304000000 1258",
        "load 0.77 0.61 0.47 2655"
    ]
    Component.onCompleted: {
        const t = Temps.describe(venus);
        eq("names in display order", t.map(x => x.name),
           ["CPU", "CPU die", "GPU", "GPU hotspot", "VRAM", "NVMe", "Chipset", "Network", "1", "2"]);
        eq("degrees from millidegrees", t[0].value, 38.125);
        eq("acpitz left out", t.some(x => x.key.startsWith("acpitz")), false);
        eq("board sensors marked", t.filter(x => x.kind === "board").length, 2);
        // a Gigabyte board's third sensor is the CPU again: no second reading, and no false "hot"
        const board = (cpu, third) => Temps.describe((cpu ? ["temp k10temp Tctl " + cpu] : []).concat(["temp gigabyte_wmi temp2 28000", "temp gigabyte_wmi temp3 " + third, "temp gigabyte_wmi temp4 29000"]));
        const names = list => list.filter(x => x.kind === "board").map(x => x.name);
        eq("repeated CPU left out, numbers kept", names(board(81000, 80000)), ["1", "3"]);
        eq("full load is the CPU's own warning", Temps.status(board(81000, 80000)).text, "● CPU warm 81°C");
        eq("third sensor kept when it differs", names(board(40000, 72000)), ["1", "2", "3"]);
        eq("and it still warns", Temps.status(board(40000, 72000)).text, "● board sensor 2 hot 72°C");
        eq("third sensor kept without a CPU sensor", names(board(0, 40000)), ["1", "2", "3"]);
        eq("ssd limits", [t[5].warn, t[5].hot], [60, 70]);
        eq("cpu limits", [t[0].warn, t[0].hot], [75, 90]);

        eq("two ssds numbered", Temps.describe(["temp nvme Composite 40000", "temp nvme Composite 50000"]).map(x => x.name), ["NVMe 1", "NVMe 2"]);
        eq("sata drives", Temps.describe(["temp drivetemp hdd 29000", "temp drivetemp ssd 25000", "temp nvme Composite 40000"]).map(x => [x.kind, x.name]),
           [["ssd", "NVMe"], ["ssd", "SATA SSD"], ["hdd", "HDD"]]);
        eq("drives name their disk", Temps.describe(["temp nvme Composite 40000 nvme0n1", "temp drivetemp hdd 29000 sdb", "temp k10temp Tctl 50000"]).map(x => x.disk), ["", "nvme0n1", "sdb"]);
        eq("hdd limits", (t => [t.warn, t.hot])(Temps.describe(["temp drivetemp hdd 29000"])[0]), [45, 55]);
        eq("status warm hdd", Temps.status(Temps.describe(["temp drivetemp hdd 48000"])).text, "● HDD warm 48°C");
        eq("two dies numbered", Temps.describe(["temp k10temp Tccd1 40000", "temp k10temp Tccd2 50000"]).map(x => x.name), ["CPU die 1", "CPU die 2"]);
        eq("unplugged board sensor left out", Temps.describe(["temp gigabyte_wmi temp1 127000", "temp gigabyte_wmi temp2 -55000", "temp gigabyte_wmi temp3 0"]).length, 0);
        eq("labelled board sensor keeps label", Temps.describe(["temp nct6798 SYSTIN 30000"]).map(x => x.name), ["SYSTIN"]);
        eq("unknown chip named by chip", Temps.describe(["temp foo_bar temp1 30000"]).map(x => [x.kind, x.name]), [["other", "foo"]]);
        eq("label with spaces", Temps.describe(["temp k10temp Tctl 30000", "temp k10temp Sensor_1 31000"]).length, 1);
        eq("malformed lines ignored", Temps.describe(["temp", "", "temp nvme Composite x", "load 1 2 3"]).length, 0);

        eq("status unknown", Temps.status([]).level, "unknown");
        eq("status normal", Temps.status(t).text, "● all temps normal");
        eq("status warm ssd", Temps.status(Temps.describe(["temp k10temp Tctl 60000", "temp nvme Composite 64000"])).text, "● NVMe warm 64°C");
        eq("status hot beats warm", Temps.status(Temps.describe(["temp k10temp Tctl 80000", "temp nvme Composite 72000"])).text, "● NVMe hot 72°C");
        eq("status board named", Temps.status(Temps.describe(["temp gigabyte_wmi temp2 58000"])).text, "● board sensor 1 warm 58°C");

        eq("temp colour custom limits", Fmt.tempColor(62, "n", "w", "h", 60, 70), "w");
        eq("temp colour default limits", Fmt.tempColor(62, "n", "w", "h"), "n");
    }
}
