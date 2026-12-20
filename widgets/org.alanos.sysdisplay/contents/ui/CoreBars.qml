import QtQuick
import org.kde.kirigami as Kirigami

// One small bar per CPU thread, rising from the bottom; turns amber above 80 %.
// Each empty track is faintly tinted from below, and the busiest thread gets a bright cap.
Row {
    id: bars
    property var values: []
    property color color: "#1fc9b3"
    property color warn: "#f5b544"
    property color track: "#14ffffff"
    readonly property int busiest: {
        let at = -1, top = 3;       // below 3 % nothing stands out
        for (let i = 0; i < shown.length; i++) if (isFinite(shown[i]) && shown[i] > top) { top = shown[i]; at = i; }
        return at;
    }
    spacing: Math.max(2, width * 0.012)
    property var shown: values       // the readings, taken on the beat so all bars glide together
    // small flickers (idle threads wobble by a few %) jump: each glide redraws the screen
    property bool glide: false
    Beat {
        onTriggered: {
            const a = bars.shown, b = bars.values;
            bars.glide = a.length === b.length && b.some((v, i) => Math.abs((v || 0) - (a[i] || 0)) >= 3);
            bars.shown = b;
        }
    }
    Repeater {
        model: bars.values.length
        delegate: Rectangle {
            id: cell
            required property int index
            readonly property real v: isFinite(bars.shown[index]) ? bars.shown[index] : 0
            readonly property color tone: v > 80 ? bars.warn : bars.color
            width: (bars.width - bars.spacing * (bars.values.length - 1)) / bars.values.length
            height: bars.height
            radius: Math.min(3, width / 3)
            gradient: Gradient {
                GradientStop { position: 0; color: bars.track }
                GradientStop { position: 1; color: Qt.rgba(bars.color.r, bars.color.g, bars.color.b, 0.10) }
            }
            Rectangle {
                id: fill
                anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius
                height: Math.max(2, parent.height * cell.v / 100)
                Behavior on height { enabled: bars.glide; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0; color: cell.tone }
                    GradientStop { position: 1; color: Qt.rgba(bars.color.r, bars.color.g, bars.color.b, 0.35) }
                }
            }
            Rectangle {
                visible: cell.index === bars.busiest
                anchors.bottom: fill.top; anchors.bottomMargin: -height
                width: parent.width; height: Math.max(2, width * 0.18); radius: height / 2
                color: Qt.lighter(cell.tone, 1.35)
            }
        }
    }
}
