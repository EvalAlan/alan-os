// The Control Centre's Night Light row: reads the helper, previews while dragging, saves on release.
import QtQuick
import QtTest
import "../../widgets/Plasma.Flex.Hub/contents/ui/lib" as Lib

Item {
    width: 300; height: 80
    Lib.NightSchedule { id: real; helper: "echo" }
    QtObject {
        id: fake
        property string text: "Starts at 5:30 PM"
        property int warmth: 3400
        property var log: []
        function preview(k) { log.push("preview " + k); }
        function stopPreview() { log.push("stop"); }
        function setWarmth(k) { warmth = k; log.push("set " + k); }
    }
    Lib.WarmthRow { id: row; width: parent.width; schedule: fake }

    TestCase {
        name: "NightSchedule"
        when: windowShown
        function cleanupTestCase() { console.log("PASS done"); }
        function test_read() {
            real.available = false;
            real.read("status\n");
            verify(!real.available);
            real.read('{"warm": true, "text": "On until 7:00 AM", "warmth": 3000}\n');
            verify(real.available && real.warm);
            compare(real.warmth, 3000);
        }
        function test_drag() {
            const s = [...row.children].find(c => c.hasOwnProperty("snapMode"));
            compare(s.value, 5500 - 3400);
            fake.log = [];
            mousePress(s, s.width / 2, 12);
            mouseMove(s, s.width - 20, 12); mouseMove(s, s.width + 40, 12);
            tryVerify(() => fake.log.includes("preview 2500"), 1000);
            mouseRelease(s, s.width + 40, 12);
            compare(fake.log.slice(-2).join(), "stop,set 2500");
            fake.warmth = 4500;
            compare(s.value, 1000);
        }
    }
}
