import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// A stuck network mount can make df hang: the thread count must not depend on it.
Item {
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SystemData { id: d; diskCmd: "sleep 30" }
    Timer {
        interval: 4000; running: true
        onTriggered: {
            ok("thread count known while df hangs", d.cpuCount >= 2, d.cpuCount);
            ok("no disks yet while df hangs", d.disks.length === 0, d.disks.length);
            Qt.quit();
        }
    }
}
