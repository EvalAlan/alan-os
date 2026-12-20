import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Fmt.js" as Fmt

// Run: QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 qml6 tests/qml/tst_fmt.qml  (prints PASS or FAIL lines)
QtObject {
    function eq(name, got, want) { console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + JSON.stringify(got) + " want " + JSON.stringify(want)); }
    Component.onCompleted: {
        eq("pct NaN is dash", Fmt.pct(NaN), "—");
        eq("pct undefined is dash", Fmt.pct(undefined), "—");
        eq("pct rounds", Fmt.pct(33.6), "34%");
        eq("fan stopped", Fmt.fan(0, 0), "stopped");
        eq("fan spinning", Fmt.fan(1491.4, 34.9), "1491 rpm · 35%");
        eq("fan without duty", Fmt.fan(900), "900 rpm");
        eq("fan unknown", Fmt.fan(NaN, NaN), "—");
        eq("temp zero is dash", Fmt.temp(0), "—");
        eq("temp", Fmt.temp(52.4), "52°");
        eq("bytes G", Fmt.bytes(9.1 * 1024 * 1024 * 1024), "9.1 G");
        eq("bytes T", Fmt.bytes(5.8 * 1024 ** 4), "5.8 T");
        eq("rate MB", Fmt.rate(12.4 * 1024 * 1024), "12.4 MB/s");
        eq("rate KB", Fmt.rate(400 * 1024), "400 KB/s");
        eq("duration", Fmt.duration(2 * 3600 + 14 * 60), "2h 14m");
        eq("duration days", Fmt.duration(86400 + 60), "1d 0h 1m");
        eq("temp colour normal", Fmt.tempColor(70, "n", "w", "h"), "n");
        eq("temp colour amber at 75", Fmt.tempColor(75, "n", "w", "h"), "w");
        eq("temp colour red at 90", Fmt.tempColor(90, "n", "w", "h"), "h");
        eq("fill amber at 85", Fmt.fillColor(85, "n", "w"), "w");
        eq("fill normal", Fmt.fillColor(84, "n", "w"), "n");
        eq("rate parts known", JSON.stringify(Fmt.rateParts(12.4 * 1024 * 1024)), JSON.stringify({ value: "12.4", unit: "MB/s" }));
        eq("rate parts unknown", JSON.stringify(Fmt.rateParts(NaN)), JSON.stringify({ value: "—", unit: "" }));
        eq("temp status unknown", Fmt.tempStatus(NaN, NaN).level, "unknown");
        eq("temp status unknown text", Fmt.tempStatus(NaN, NaN).text, "● temps unknown");
        eq("temp status one known", Fmt.tempStatus(NaN, 60).level, "normal");
        eq("temp status warm", Fmt.tempStatus(80, 50).level, "warm");
        eq("temp status hot", Fmt.tempStatus(50, 95).text, "● running hot");
        eq("peak and average", Fmt.peakAvg([2, 4, NaN, 12]), "peak 12% · avg 6%");
        eq("peak and average of nothing", Fmt.peakAvg([]), "");
        eq("lowest", Fmt.lowest([120, NaN, 0, 86, 118]), 86);
        eq("lowest of nothing", isNaN(Fmt.lowest([])), true);
        Qt.quit();
    }
}
