import QtQuick

// A number in the monospace font so digits don't jitter as they change.
Text {
    property var pal
    property real size: 16
    property string family: ""
    color: pal ? pal.text : "white"
    font.pixelSize: size
    font.family: family
}
