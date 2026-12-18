import QtQuick
import QtQuick.Effects

// Soft neon glow used under arcs and graph lines.
MultiEffect {
    property color color: "#1fc9b3"
    shadowEnabled: true
    shadowColor: color
    shadowBlur: 0.45
    shadowOpacity: 0.75
    shadowHorizontalOffset: 0
    shadowVerticalOffset: 0
    autoPaddingEnabled: true
}
