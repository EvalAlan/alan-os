import QtQuick

// Small uppercase label with wide tracking ("CPU · 7800X3D").
Text {
    property var pal
    property real size: 12
    color: pal ? pal.subtext : "#94a3b8"
    font.pixelSize: size
    font.letterSpacing: size * 0.2
    font.capitalization: Font.AllUppercase
}
