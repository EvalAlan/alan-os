import QtQuick

AnimatedImage {
    property real naturalWidth: 0
    property real naturalHeight: 0
    source: win.url(win.path)
    fillMode: Image.PreserveAspectFit
    autoTransform: true
    asynchronous: true
    onStatusChanged: {
        if (status === Image.Ready && !naturalWidth) { naturalWidth = implicitWidth; naturalHeight = implicitHeight; }
        if (status === Image.Error) view.source = "OtherView.qml";
    }
}
