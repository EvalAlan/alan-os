import QtQuick
import "Fmt.js" as Fmt

// Top processes: the app (and how many processes it has), share of the whole CPU, memory.
Column {
    id: list
    property var rows: []
    property var pal
    property string mono: ""
    property real fontSize: 13
    spacing: 0
    Repeater {
        // only as many rows as fit
        model: list.rows.slice(0, Math.max(0, Math.floor(list.height / (list.fontSize * 1.75))))
        delegate: Item {
            required property var modelData
            width: list.width; height: list.fontSize * 1.75
            Text {
                id: app
                anchors.left: parent.left
                width: Math.min(implicitWidth, cpu.x - list.fontSize - (times.visible ? times.width + times.anchors.leftMargin : 0))
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name; elide: Text.ElideRight
                color: list.pal.text; font.pixelSize: list.fontSize
            }
            Text {
                id: times
                visible: modelData.count > 1
                anchors.left: app.right; anchors.leftMargin: list.fontSize * 0.5; anchors.baseline: app.baseline
                text: "×" + modelData.count
                color: list.pal.subtext; font.pixelSize: list.fontSize * 0.85
            }
            Text {
                id: cpu
                anchors.right: mem.left; anchors.verticalCenter: parent.verticalCenter
                width: list.fontSize * 4.5; horizontalAlignment: Text.AlignRight
                text: Fmt.num(modelData.cpu, 1) + (isFinite(modelData.cpu) ? "%" : "")
                color: list.pal.subtext; font.pixelSize: list.fontSize; font.family: list.mono
            }
            Text {
                id: mem
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: list.fontSize * 5.5; horizontalAlignment: Text.AlignRight
                text: Fmt.bytes(modelData.memory)
                color: list.pal.subtext; font.pixelSize: list.fontSize; font.family: list.mono
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: list.pal.track }
        }
    }
}
