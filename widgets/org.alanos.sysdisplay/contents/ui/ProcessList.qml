import QtQuick
import "Fmt.js" as Fmt

// Top processes: name, share of the whole CPU, memory.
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
                anchors.left: parent.left; anchors.right: cpu.left; anchors.rightMargin: list.fontSize
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name; elide: Text.ElideRight
                color: list.pal.text; font.pixelSize: list.fontSize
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
