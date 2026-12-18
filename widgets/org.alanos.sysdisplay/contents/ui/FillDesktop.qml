import QtQuick

// Keeps the widget's box on the desktop as big as the whole desktop.
// Plasma places a new widget at its preferred size, but after that it keeps the box's saved
// size, and it shrinks the box when the screen shrinks (monitors off overnight) without growing
// it back. So find the box (the ancestor whose `layout` is Plasma's AppletsLayout, which has
// cellWidth) and refit it whenever it or the desktop changes size.
QtObject {
    id: fill
    property Item applet
    property Item box: null

    function findBox() {
        for (let p = applet ? applet.parent : null; p; p = p.parent) {
            if (p.layout !== undefined && p.layout && p.layout.cellWidth !== undefined) return p;
        }
        return null;
    }
    function fit() {
        if (!box) box = findBox();
        if (!box) return;
        const d = box.layout;
        if (d.width <= 0 || d.height <= 0) return;
        if (box.x !== 0) box.x = 0;
        if (box.y !== 0) box.y = 0;
        if (box.width !== d.width) box.width = d.width;
        if (box.height !== d.height) box.height = d.height;
    }
    function later() { Qt.callLater(fit); }

    property Connections boxWatch: Connections {
        target: fill.box
        function onXChanged() { fill.later(); }
        function onYChanged() { fill.later(); }
        function onWidthChanged() { fill.later(); }
        function onHeightChanged() { fill.later(); }
    }
    property Connections deskWatch: Connections {
        target: fill.box ? fill.box.layout : null
        function onWidthChanged() { fill.later(); }
        function onHeightChanged() { fill.later(); }
    }
    // the box appears a moment after the widget, like the wallpaper
    property Timer finder: Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: fill.box === null
        onTriggered: fill.fit()
    }
}
