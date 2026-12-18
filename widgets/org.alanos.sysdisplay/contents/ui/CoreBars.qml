import QtQuick

// One small bar per CPU thread, rising from the bottom; turns amber above 80 %.
Row {
    id: bars
    property var values: []
    property color color: "#1fc9b3"
    property color warn: "#f5b544"
    property color track: "#14ffffff"
    spacing: Math.max(2, width * 0.012)
    Repeater {
        model: bars.values.length
        delegate: Rectangle {
            required property int index
            readonly property real v: isFinite(bars.values[index]) ? bars.values[index] : 0
            width: (bars.width - bars.spacing * (bars.values.length - 1)) / bars.values.length
            height: bars.height
            radius: Math.min(3, width / 3)
            color: bars.track
            Rectangle {
                anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius
                height: Math.max(2, parent.height * parent.v / 100)
                Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0; color: parent.parent.v > 80 ? bars.warn : bars.color }
                    GradientStop { position: 1; color: Qt.rgba(bars.color.r, bars.color.g, bars.color.b, 0.35) }
                }
            }
        }
    }
}
