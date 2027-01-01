import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Under the tiles: when Night Light comes and goes, and how warm it is. Dragging previews the warmth.
Item {
    id: root
    property var schedule
    readonly property int coolest: 5500
    readonly property int warmest: 2500
    function kelvin(v) { return Math.round((coolest - v) / 100) * 100; }
    height: label.implicitHeight + slider.height + Kirigami.Units.smallSpacing

    Kirigami.Heading {
        id: label
        level: 5
        width: parent.width
        elide: Text.ElideRight
        text: "Night Light" + " · " + (root.schedule ? root.schedule.text : "")
    }
    Slider {
        id: slider
        anchors { left: parent.left; right: parent.right; top: label.bottom; topMargin: Kirigami.Units.smallSpacing }
        height: 24
        // to the right is warmer
        from: 0; to: root.coolest - root.warmest   // no stepSize: it draws tick marks
        onMoved: previewSoon.start()
        onPressedChanged: {
            if (pressed) return;
            previewSoon.stop();
            root.schedule.stopPreview();
            root.schedule.setWarmth(root.kelvin(value));
        }
        Accessible.name: "Night Light warmth"
        ToolTip.visible: pressed
        ToolTip.text: root.kelvin(value) + " K"
        Binding on value {
            when: !slider.pressed
            value: root.coolest - Math.max(root.warmest, Math.min(root.coolest, root.schedule ? root.schedule.warmth : 3400))
            restoreMode: Binding.RestoreNone
        }
    }
    Timer { id: previewSoon; interval: 60; onTriggered: root.schedule.preview(root.kelvin(slider.value)) }
}
