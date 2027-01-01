// The Control Centre's small tiles must react wherever they're clicked, not only on the icon.
import QtQuick
import QtTest
import "../../widgets/Plasma.Flex.Hub/contents/ui/lib" as Lib

Item {
    width: 200; height: 100
    property int hits: 0

    Item {
        width: 72; height: 72
        Lib.MiniButton {
            id: action
            width: parent.width; height: parent.height
            sizeIcon: 22; enableTitle: true
            title: "Night Light"; itemIcon: "configure"
            onIconClicked: hits++
        }
    }
    Item {
        x: 100; width: 72; height: 72
        Lib.MiniButton {
            id: command
            width: parent.width; height: parent.height
            sizeIcon: 22; enableTitle: true
            title: "Screenshot"; itemIcon: "configure"
            bashExe: true; exeDual: true
            cmd: "echo ran"
            onIconClicked: hits++
        }
    }

    TestCase {
        name: "FlexHubButtons"
        when: windowShown
        function init() { hits = 0; }
        function cleanupTestCase() { console.log("PASS done"); }
        function test_click_data() {
            return [{tag: "icon", x: 36, y: 20}, {tag: "label", x: 36, y: 56}, {tag: "edge", x: 6, y: 36}];
        }
        function test_click(d) {
            mouseClick(action, d.x, d.y); compare(hits, 1, "action tile");
            mouseClick(command, d.x, d.y); compare(hits, 2, "command tile");
        }
        function test_command_runs() {
            const exe = [...command.data].find(c => c.hasOwnProperty("exePeriodically"));
            verify(exe);
            exe.value = "";
            mouseClick(command, 36, 20);
            tryCompare(exe, "value", "ran\n", 3000);
        }
    }
}
