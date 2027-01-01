// Alan-OS Quick Look. Arguments after "--": kind, file, MIME type, size in bytes (-1: folder), text copy.
import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Window {
    id: win
    readonly property var args: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
    readonly property string kind: args[0] || "other"
    readonly property string path: args[1] || ""
    readonly property string mime: args[2] || ""
    readonly property real size: Number(args[3] || 0)
    readonly property string name: path.slice(path.lastIndexOf("/") + 1)

    // a file name can hold #, ? or %, which mean something else in a URL
    function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/"); }
    function sizeText(n) {
        if (n < 0) return "Folder";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1000 && i < units.length - 1) { n /= 1000; i++; }
        return (i ? n.toFixed(1) : n) + " " + units[i];
    }

    readonly property int edge: 12
    readonly property real roomW: Screen.width * 0.72
    readonly property real roomH: Screen.height * 0.78
    readonly property size wanted: {
        const c = view.item, w = c ? c.naturalWidth || 0 : 0, h = c ? c.naturalHeight || 0 : 0;
        if (w > 0 && h > 0) {
            const k = Math.min(1, roomW / w, (roomH - header.height) / h);
            return Qt.size(Math.max(360, w * k), Math.max(160, h * k));
        }
        if (kind === "text" || kind === "pdf") return Qt.size(Math.min(roomW, 860), roomH - header.height);
        return Qt.size(440, 200);
    }
    title: name
    width: wanted.width + 2 * edge + 8
    height: wanted.height + header.height + edge + 8
    flags: Qt.FramelessWindowHint
    // open at the right size: wait for a picture's or film's own, but not for long
    visible: late || (view.status === Loader.Ready && !(view.item.naturalWidth <= 0))
    property bool late: false
    Timer { running: true; interval: 1200; onTriggered: win.late = true }
    onClosing: Qt.quit()
    onVisibleChanged: if (visible) requestActivate()

    mainItem: Item {
        focus: true
        Keys.onPressed: event => {
            if ([Qt.Key_Space, Qt.Key_Escape].includes(event.key)) { event.accepted = true; Qt.quit(); }
        }

        Item {
            id: header
            x: win.edge; width: parent.width - 2 * win.edge; height: 36
            DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }
            Text {
                anchors { left: parent.left; right: about.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: win.name; textFormat: Text.PlainText
                color: Kirigami.Theme.textColor
                font.bold: true
                elide: Text.ElideMiddle
            }
            Text {
                id: about
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: win.sizeText(win.size); color: Kirigami.Theme.textColor; opacity: 0.65
            }
        }
        Loader {
            id: view
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom
                      leftMargin: win.edge; rightMargin: win.edge; bottomMargin: win.edge }
            clip: true
            source: ({ image: "ImageView.qml", pdf: "PdfView.qml", text: "TextView.qml",
                       video: "MediaView.qml", audio: "MediaView.qml" })[win.kind] || "OtherView.qml"
            onStatusChanged: if (status === Loader.Error) source = "OtherView.qml"   // an optional Qt module is missing
        }
    }
}
