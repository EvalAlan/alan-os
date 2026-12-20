import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A ring gauge: track, gradient arc with a soft glow, big value and a small label inside.
Item {
    id: ring
    property real value: 0              // 0–100; NaN draws an empty ring
    property color color: "#1fc9b3"
    property color track: "#14ffffff"
    property string big: ""
    property string small: ""
    property color textColor: "white"
    property color subColor: "#94a3b8"
    property real thickness: width * 0.07
    property string fontFamily: ""
    implicitWidth: 100; implicitHeight: width

    readonly property real target: isFinite(value) ? Math.max(0, Math.min(100, value)) : 0
    property real shown: target
    // glide to each new reading on the beat instead of jumping (follows Plasma's animation speed)
    // a change too small to see jumps: each glide redraws the screen for its whole length
    property bool glide: false
    Beat { onTriggered: { ring.glide = Math.abs(ring.target - ring.shown) >= 1; ring.shown = ring.target; } }
    Behavior on shown { enabled: ring.glide; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

    readonly property real r: (Math.min(width, height) - thickness) / 2 - thickness * 0.4

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeColor: ring.track; strokeWidth: ring.thickness
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 }
        }
    }
    Shape {
        id: arc
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: true
        layer.effect: Glow { color: ring.color }
        ShapePath {
            fillColor: "transparent"; strokeWidth: ring.thickness; capStyle: ShapePath.RoundCap
            strokeColor: ring.color
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 3.6 * ring.shown }
        }
        visible: ring.shown > 0.3
    }
    Column {
        anchors.centerIn: parent
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ring.big; color: ring.textColor; font.family: ring.fontFamily
            font.pixelSize: ring.width * 0.24; font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ring.small.toUpperCase(); color: ring.subColor; font.family: ring.fontFamily
            font.pixelSize: ring.width * 0.085; font.letterSpacing: ring.width * 0.012
        }
    }
}
