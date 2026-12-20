import QtQuick

// Fires on every whole second of the clock. Gauges take their new reading on this beat
// rather than the moment it arrives, so all their glides run together: one short burst of
// redrawing a second instead of several (readings arrive at slightly different times).
Timer {
    function align() { interval = 1000 - Date.now() % 1000 + 5; }
    running: true
    repeat: true
    Component.onCompleted: align()
    onTriggered: align()
}
