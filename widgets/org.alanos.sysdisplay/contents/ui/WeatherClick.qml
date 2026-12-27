import QtQuick

// Makes the weather clickable. Handlers rather than a MouseArea, so it takes no cell in a layout.
Item {
    id: click
    visible: false
    required property var style         // the StyleBase whose card it opens
    readonly property list<QtObject> handlers: [
        TapHandler {
            parent: click.parent
            gesturePolicy: TapHandler.ReleaseWithinBounds   // so Plasma's own press handling can't take the click
            onTapped: click.style.weatherOpen = !click.style.weatherOpen
        },
        HoverHandler { parent: click.parent; cursorShape: Qt.PointingHandCursor }
    ]
}
