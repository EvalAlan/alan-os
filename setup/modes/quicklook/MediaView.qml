import QtQuick
import QtQuick.Controls
import QtMultimedia
import org.kde.kirigami as Kirigami

Item {
    // sound has no size of its own; a film's comes from its details, known before its first frame
    readonly property size film: player.metaData.value(MediaMetaData.Resolution) || Qt.size(0, 0)
    property real naturalWidth: win.kind === "audio" ? 1 : film.width
    property real naturalHeight: film.height > 0 ? film.height + 40 : 0
    function clock(ms) { return Math.floor(ms / 60000) + ":" + String(Math.floor(ms / 1000) % 60).padStart(2, "0"); }

    MediaPlayer {
        id: player
        source: win.url(win.path)
        videoOutput: video
        audioOutput: AudioOutput {}
        onErrorOccurred: view.source = "OtherView.qml"
        Component.onCompleted: player.play()
    }
    VideoOutput {
        id: video
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: controls.top }
    }
    Kirigami.Icon {
        visible: win.kind === "audio"
        anchors.centerIn: video
        width: 96; height: 96; source: "audio-x-generic"
    }
    Row {
        id: controls
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 40; spacing: 8
        ToolButton {
            id: playButton
            anchors.verticalCenter: parent.verticalCenter
            focusPolicy: Qt.NoFocus   // Space closes the preview
            icon.name: player.playing ? "media-playback-pause" : "media-playback-start"
            onClicked: player.playing ? player.pause() : player.play()
        }
        Slider {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - playButton.width - time.width - 16
            focusPolicy: Qt.NoFocus
            to: Math.max(1, player.duration); value: player.position
            onMoved: player.position = value
        }
        Text {
            id: time
            anchors.verticalCenter: parent.verticalCenter
            text: clock(player.position) + " / " + clock(player.duration)
            color: Kirigami.Theme.textColor
        }
    }
}
