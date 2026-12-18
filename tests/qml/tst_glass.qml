import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The frosted glass must capture the part of the wallpaper behind it, even after an
// ancestor moves (edit mode drag, desktop layout change) with the card's size unchanged.
Item {
    width: 800; height: 600
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    Rectangle { id: wp; anchors.fill: parent; color: "navy" }
    UI.SysPalette { id: pal }
    Item {
        id: holder
        x: 100; y: 50; width: 300; height: 200
        UI.Glass { id: glass; anchors.fill: parent; wallpaper: wp; pal: pal }
    }
    Component.onCompleted: {
        glass.refresh();
        ok("captures where it sits", glass.captureRect.x === 100 && glass.captureRect.y === 50, JSON.stringify(glass.captureRect));
        holder.x = 400; holder.y = 300;
        glass.refresh();
        ok("follows a moved ancestor", glass.captureRect.x === 400 && glass.captureRect.y === 300, JSON.stringify(glass.captureRect));
        ok("keeps its size", glass.captureRect.width === 300 && glass.captureRect.height === 200);
        Qt.quit();
    }
}
