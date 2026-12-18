import QtQuick
import QtQuick.Effects

// A frosted glass card: the wallpaper behind it, blurred, under a slate tint and a fine edge.
// Without the wallpaper item (still loading, or not on a desktop) it shows the tint alone.
Item {
    id: glass
    property Item wallpaper: null
    property var pal
    property real radius: 18
    default property alias content: inner.data

    Item {
        id: blurClip
        anchors.fill: parent
        visible: glass.wallpaper !== null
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
            sourceRect: {
                if (!glass.wallpaper) return Qt.rect(0, 0, 0, 0);
                // depend on size and position so the crop follows any re-layout
                const _ = glass.width + glass.height + glass.x + glass.y;
                const p = glass.mapToItem(glass.wallpaper, 0, 0);
                return Qt.rect(p.x, p.y, glass.width, glass.height);
            }
        }
        Timer { interval: 30000; running: glass.wallpaper !== null; repeat: true; onTriggered: src.scheduleUpdate() }
        Connections { target: glass; function onWidthChanged() { src.scheduleUpdate(); } function onHeightChanged() { src.scheduleUpdate(); } function onWallpaperChanged() { src.scheduleUpdate(); } }
        MultiEffect {
            anchors.fill: parent
            source: src
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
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
        x: glass.radius; width: parent.width - 2 * glass.radius; height: 1; y: 1
        color: Qt.rgba(1, 1, 1, glass.pal.light ? 0.5 : 0.10)
    }
    Item { id: inner; anchors.fill: parent }
}
