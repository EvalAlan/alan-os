import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt
import "DiskUse.js" as DiskUse

// What takes up space: a tab for each drive, its largest folders as bars, and a click to go into
// one. Opened by clicking a drive in any style. It only looks; "open folder" hands over to the
// file manager.
PopCard {
    id: card
    readonly property var drives: sys ? sys.disks : []
    property string mount: ""
    property string path: ""            // the folder shown; "" = where the drive's space is (DiskUse.start)
    readonly property var use: sys && sys.diskUse[mount] ? sys.diskUse[mount] : null
    readonly property bool measuring: !!(sys && sys.measuring[mount])
    readonly property string here: use ? (DiskUse.has(use, path) ? path : DiskUse.start(use)) : ""
    readonly property var drive: drives.find(d => d.mount === mount) || null
    property real now: Date.now() / 1000

    tabs: drives.map(d => ({ id: d.name, text: d.name }))
    note: measuring ? "measuring…" : use ? "measured " + DiskUse.age(use.at, now) : ""
    onTabClicked: index => show(drives[index].mount)

    function show(which) {
        const i = Math.max(0, drives.findIndex(d => d.mount === which));
        if (!drives.length) return;
        tab = i; mount = drives[i].mount; path = "";
        now = Date.now() / 1000;
        sys.openDiskUse(mount);
    }
    Timer { interval: 30000; repeat: true; running: card.open; onTriggered: card.now = Date.now() / 1000 }

    component Link: Text {
        id: link
        signal clicked()
        property bool lit: false
        color: lit || linkMouse.containsMouse ? card.ink : card.inkSoft
        font.family: card.uiFont; font.pixelSize: 0.75 * card.u
        MouseArea { id: linkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: link.clicked() }
    }

    // where we are, each part a way back up, and what can be done here
    RowLayout {
        visible: !!card.use
        Layout.fillWidth: true
        spacing: 1.2 * card.u
        Row {
            Layout.fillWidth: true
            clip: true
            spacing: 0.35 * card.u
            Repeater {
                model: card.use ? DiskUse.trail(card.use, card.here).slice(-4) : []     // the nearest folders, when deep
                delegate: Row {
                    id: crumb
                    required property var modelData
                    required property int index
                    spacing: 0.35 * card.u
                    Text { visible: crumb.index > 0; text: "›"; color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 0.75 * card.u }
                    Link {
                        objectName: "crumb"
                        text: crumb.modelData.name; textFormat: Text.PlainText; lit: crumb.modelData.path === card.here
                        onClicked: card.path = crumb.modelData.path
                    }
                }
            }
        }
        Link { objectName: "openFolder"; text: "open folder"; onClicked: Qt.openUrlExternally("file://" + card.here.split("/").map(encodeURIComponent).join("/")) }
        Link { objectName: "measure"; visible: !card.measuring; text: "measure again"; onClicked: card.sys.measureDisk(card.mount) }
    }

    ColumnLayout {
        visible: !!card.use
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 0
        Repeater {
            model: card.open && card.use ? DiskUse.rows(card.use, card.here, 9) : []
            delegate: Item {
                id: row
                required property var modelData
                objectName: "folder"
                Layout.fillWidth: true; Layout.preferredHeight: 1.5 * card.u
                Rectangle { anchors { fill: parent; leftMargin: -0.4 * card.u; rightMargin: -0.4 * card.u } radius: 0.4 * card.u; color: card.track; visible: rowMouse.containsMouse && row.modelData.more }
                RowLayout {
                    anchors.fill: parent
                    spacing: 0.8 * card.u
                    Text {
                        Layout.preferredWidth: 15 * card.u
                        text: row.modelData.name; textFormat: Text.PlainText; elide: Text.ElideMiddle
                        color: row.modelData.path ? card.ink : card.inkSoft
                        font.family: card.uiFont; font.pixelSize: 0.8 * card.u; font.weight: card.bare ? Font.Light : Font.Normal
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: card.bare ? Math.max(2, 0.16 * card.u) : 0.35 * card.u
                        radius: height / 2; color: card.track
                        Rectangle {
                            height: parent.height; radius: height / 2
                            width: Math.max(height, parent.width * row.modelData.share / 100)
                            color: !row.modelData.path ? card.pal.subtext : card.bare ? card.inkSoft : card.pal.accent
                        }
                    }
                    Value { pal: card.pal; family: card.mono; size: 0.78 * card.u; color: card.ink; horizontalAlignment: Text.AlignRight; text: Fmt.bytes(row.modelData.size); Layout.preferredWidth: 4.2 * card.u }
                    Text { text: "›"; opacity: row.modelData.more ? 1 : 0; color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 1 * card.u }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent; hoverEnabled: true; enabled: row.modelData.more
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.path = row.modelData.path
                }
            }
        }
        Item { Layout.fillHeight: true }
        Caption {
            Layout.fillWidth: true; elide: Text.ElideRight
            readonly property real counted: card.use ? DiskUse.sizeOf(card.use, card.mount) : NaN
            pal: card.pal; color: card.inkSoft; size: 0.55 * card.u
            // a compressing filesystem (btrfs) stores less than its files' sizes add up to
            text: !card.drive ? "" : Fmt.bytes(card.drive.used) + " of " + Fmt.bytes(card.drive.total) + " in use"
                + (counted > card.drive.used * 1.02 ? " · folder sizes are before compression" : "")
        }
    }

    Text {
        objectName: "storageMessage"
        visible: !card.use
        Layout.fillWidth: true; Layout.fillHeight: true
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
        color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 0.9 * card.u
        text: card.measuring ? "Measuring this drive for the first time. A big hard drive takes a few minutes; you can close this meanwhile."
                             : "This drive hasn't been measured."
    }
}
