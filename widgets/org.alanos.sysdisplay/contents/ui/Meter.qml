import QtQuick

// A thin rounded fill bar with a glow on the filled part.
Item {
    id: meter
    property real value: 0          // 0–100
    property color color: "#1fc9b3"
    property color track: "#14ffffff"
    implicitHeight: 6
    Rectangle { anchors.fill: parent; radius: height / 2; color: meter.track }
    Rectangle {
        height: parent.height; radius: height / 2
        width: parent.width * (isFinite(meter.value) ? Math.max(0, Math.min(100, meter.value)) / 100 : 0)
        Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(meter.color.r, meter.color.g, meter.color.b, 0.55) }
            GradientStop { position: 1; color: meter.color }
        }
        layer.enabled: true
        layer.effect: Glow { color: meter.color; shadowBlur: 0.3 }
    }
}
