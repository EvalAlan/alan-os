import QtQuick
import QtQuick.Effects

// A frosted glass card: the wallpaper behind it, blurred, under a slate tint and a fine edge.
// Without the wallpaper item (still loading, or not on a desktop) it shows the tint alone.
Item {
    id: glass
    property Item wallpaper: null
    property var pal
    property real radius: 18
    property bool bare: false       // the content alone, no glass (Floating type)
    default property alias content: inner.data

    // The part of the wallpaper behind the card. Set on each refresh (not bound) so it also
    // follows moves of an ancestor, which bindings on the card's own geometry don't see.
    property rect captureRect: Qt.rect(0, 0, 0, 0)
    function refresh() {
        if (!wallpaper || bare) return;
        const p = mapToItem(wallpaper, 0, 0);
        captureRect = Qt.rect(p.x, p.y, width, height);
        src.scheduleUpdate();
    }

    Item {
        id: blurClip
        anchors.fill: parent
        visible: glass.wallpaper !== null && !glass.bare
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        ShaderEffectSource {
            id: src
            anchors.fill: parent
            visible: false
            sourceItem: glass.wallpaper
            // The wallpaper only changes every few minutes: capture it now and then, not every frame.
            live: false
            hideSource: false
            sourceRect: glass.captureRect
        }
        Timer { interval: 30000; running: glass.wallpaper !== null && !glass.bare; repeat: true; onTriggered: glass.refresh() }
        Connections { target: glass; function onWidthChanged() { glass.refresh(); } function onHeightChanged() { glass.refresh(); } function onWallpaperChanged() { glass.refresh(); } function onXChanged() { glass.refresh(); } function onYChanged() { glass.refresh(); } }
        MultiEffect {
            anchors.fill: parent
            source: src
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
            // squeeze the wallpaper's range toward the middle, so cards over a bright part
            // (a planet, a nebula) look like the same glass as cards over dark sky
            contrast: -0.35
            brightness: -0.08
        }
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: glass.radius; color: "black" }
    }
    Rectangle {
        visible: !glass.bare
        anchors.fill: parent
        radius: glass.radius
        gradient: Gradient {
            GradientStop { position: 0; color: glass.pal.glassTop }
            GradientStop { position: 1; color: glass.pal.glassBottom }
        }
        border.width: 1
        border.color: glass.pal.edge
    }
    // a faint highlight along the top edge
    Rectangle {
        visible: !glass.bare
        x: glass.radius; width: parent.width - 2 * glass.radius; height: 1; y: 1
        color: Qt.rgba(1, 1, 1, glass.pal.light ? 0.5 : 0.10)
    }
    Item { id: inner; anchors.fill: parent }
}
