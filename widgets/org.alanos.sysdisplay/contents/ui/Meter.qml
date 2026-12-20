import QtQuick
import org.kde.kirigami as Kirigami

// A thin rounded fill bar with a glow on the filled part.
Item {
    id: meter
    property real value: 0          // 0–100
    property color color: "#1fc9b3"
    property color track: "#14ffffff"
    implicitHeight: 6
    readonly property real target: isFinite(value) ? Math.max(0, Math.min(100, value)) : 0
    property real shown: target
    // a change too small to see jumps: each glide redraws the screen for its whole length
    property bool glide: false
    Beat { onTriggered: { meter.glide = Math.abs(meter.target - meter.shown) >= 3; meter.shown = meter.target; } }
    Rectangle { anchors.fill: parent; radius: height / 2; color: meter.track }
    Rectangle {
        height: parent.height; radius: height / 2
        width: parent.width * meter.shown / 100
        Behavior on width { enabled: meter.glide; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(meter.color.r, meter.color.g, meter.color.b, 0.55) }
            GradientStop { position: 1; color: meter.color }
        }
        layer.enabled: true
        layer.effect: Glow { color: meter.color; shadowBlur: 0.3 }
    }
}
