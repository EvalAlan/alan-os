import QtQuick
import org.kde.kirigami as Kirigami

Item {
    Column {
        anchors.centerIn: parent
        spacing: 10
        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 96; height: 96
            source: win.size < 0 ? "folder" : win.mime.replace("/", "-")
            fallback: "unknown"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: win.size < 0 ? "Folder" : "No preview for this kind of file"
            color: Kirigami.Theme.textColor; opacity: 0.7
        }
    }
}
