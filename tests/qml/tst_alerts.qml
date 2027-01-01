// Alerts.js: one alert per problem, after a minute of heat, and not again until it has calmed down.
import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Alerts.js" as Alerts
import "../../widgets/org.alanos.sysdisplay/contents/ui/Fmt.js" as Fmt

QtObject {
    function eq(name, got, want) {
        got = JSON.stringify(got); want = JSON.stringify(want);
        console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + got + " want " + want);
    }
    property var state: ({})
    property int now: 0
    // the alert titles over some seconds, at one reading every 10 s
    function run(seconds, temps, disks) {
        const out = [];
        for (const end = now + seconds; now < end; now += 10) {
            const r = Alerts.step(state, temps, disks, now);
            state = r.state;
            r.alerts.forEach(a => out.push(a.title));
        }
        return out;
    }
    function cpu(v) { return [{ key: "k10temp/Tctl", kind: "cpu", name: "CPU", value: v, warn: 75, hot: 90 }]; }
    function disk(p) { return [{ name: "Games", mount: "/mnt/g", percent: p }]; }
    Component.onCompleted: {
        eq("normal", run(300, cpu(60), disk(84)), []);
        eq("a spike", run(50, cpu(95)), []);
        eq("warm isn't hot", run(600, cpu(80)), []);
        eq("hot for a minute, told once", run(900, cpu(95)), ["CPU is too hot"]);
        eq("a short dip", run(60, cpu(60)).concat(run(300, cpu(95))), []);
        eq("calm, then hot again", run(320, cpu(60)).concat(run(120, cpu(95))), ["CPU is too hot"]);
        eq("no reading", run(100, [], []), []);
        eq("guessed limits stay quiet", run(300, [{ key: "b", kind: "board", name: "2", value: 99, warn: 55, hot: 70 }]), []);
        eq("full drive, told once", run(300, [], disk(95.5)), ["Games is nearly full"]);
        eq("hovering", run(50, [], disk(94)).concat(run(50, [], disk(96))), []);
        eq("room, then full again", run(50, [], disk(80)).concat(run(50, [], disk(96))), ["Games is nearly full"]);
        eq("quoted for the shell", Alerts.command({ title: "it's $(x)", body: "b", urgent: false }).includes("-- 'it'\\''s $(x)' 'b'"), true);
        eq("normal stays plain", Fmt.tempMark(40, "#a", "#b"), "40°C");
        eq("warm is marked", Fmt.tempMark(80, "#a", "#b"), "<font color='#a'>80°C</font>");
        eq("unknown", Fmt.tempMark(NaN, "#a", "#b"), "—");
        Qt.exit(0);
    }
}
