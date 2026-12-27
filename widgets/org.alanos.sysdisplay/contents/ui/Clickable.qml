import QtQuick

// Makes the item it is in clickable. Handlers rather than a MouseArea, so it takes no cell in a layout.
Item {
    id: click
    visible: false
    property Item target: parent
    signal tapped()
    readonly property list<QtObject> handlers: [
        TapHandler {
            parent: click.target
            enabled: click.enabled
            gesturePolicy: TapHandler.ReleaseWithinBounds   // so Plasma's own press handling can't take the click
            onTapped: click.tapped()
        },
        HoverHandler { parent: click.target; enabled: click.enabled; cursorShape: Qt.PointingHandCursor }
    ]
}
