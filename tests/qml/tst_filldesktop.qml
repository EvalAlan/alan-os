import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The display's box on the desktop is kept as big as the desktop. Plasma saves the box's
// size and can shrink it (monitors off overnight); the display must grow back by itself.
// Stand-ins: Plasma's AppletsLayout has cellWidth, and each widget's box has a layout property.
Item {
    width: 1000; height: 700
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    function geo(i) { return i.x + "," + i.y + " " + i.width + "x" + i.height; }
    Item {
        id: desk
        width: 900; height: 600
        property real cellWidth: 18
        Item {
            id: box
            property Item layout: desk
            x: 40; y: 30; width: 368; height: 224
            Item { id: applet; anchors.fill: parent; UI.FillDesktop { applet: applet } }
        }
    }
    Timer {
        id: step; interval: 50; property int n: 0; repeat: true; running: true
        onTriggered: {
            n++;
            if (n === 1) {
                ok("fills a small saved box", geo(box) === "0,0 900x600", geo(box));
                box.width = 368; box.height = 224; box.x = 12;   // Plasma shrinks it again
            } else if (n === 2) {
                ok("grows back after Plasma shrinks it", geo(box) === "0,0 900x600", geo(box));
                desk.width = 1920; desk.height = 1080;          // the screen changes size
            } else {
                ok("follows the desktop's size", geo(box) === "0,0 1920x1080", geo(box));
                Qt.quit();
            }
        }
    }
}
