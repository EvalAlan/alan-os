import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The smooth graph line must pass through every reading and never overshoot it: a curve that
// dips below the floor or above a peak would draw values that never happened.
Item {
    width: 400; height: 100
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.HistoryGraph { id: g; anchors.fill: parent; values: [0, 0, 100, 0, 50, 50, 3, 0, 0, 80] }
    UI.HistoryGraph { id: empty; anchors.fill: parent; values: [5] }
    Component.onCompleted: {
        const nums = g.line.replace(/[MC]/g, " ").trim().split(/\s+/).map(Number);
        const ys = nums.filter((v, i) => i % 2 === 1);
        const top = Math.min.apply(null, g.points.map(p => p.y)), floor = Math.max.apply(null, g.points.map(p => p.y));
        ok("line starts at the first reading", nums[0] === 0 && Math.abs(nums[1] - g.points[0].y) < 0.1, g.line.slice(0, 30));
        ok("ends on the newest reading", Math.abs(ys[ys.length - 1] - g.last.y) < 0.1 && Math.abs(nums[nums.length - 2] - g.last.x) < 0.1);
        ok("no control point above the highest reading", ys.every(y => y >= top - 0.1), top + " " + Math.min.apply(null, ys));
        ok("no control point below the floor", ys.every(y => y <= floor + 0.1), floor + " " + Math.max.apply(null, ys));
        ok("flat runs stay flat", g.line.indexOf("C") > 0 && ys.slice(1, 4).every(y => Math.abs(y - g.points[0].y) < 0.1), JSON.stringify(ys.slice(0, 4)));
        ok("one reading draws nothing", empty.line === "" && empty.points.length === 0);
        Qt.quit();
    }
}
