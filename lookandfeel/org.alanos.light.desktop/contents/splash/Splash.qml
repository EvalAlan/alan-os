/*
    Alan-OS splash: the logo on slate with a thin macOS-style progress bar.
    SPDX-License-Identifier: GPL-2.0-or-later  (based on the Breeze splash by Marco Martin)
*/
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    property int stage
    gradient: Gradient {
        GradientStop { position: 0.0; color: "#e9eff6" }
        GradientStop { position: 1.0; color: "#c9d5e4" }
    }

    onStageChanged: {
        if (stage == 2) intro.running = true;
        else if (stage == 5) outro.running = true;
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: logo
            readonly property real size: Kirigami.Units.gridUnit * 6
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Kirigami.Units.gridUnit
            source: "images/logo-dark.svg"
            sourceSize.width: size
            sourceSize.height: size
            asynchronous: true
        }

        Rectangle {   // progress track
            id: track
            width: Kirigami.Units.gridUnit * 11
            height: Math.round(Kirigami.Units.gridUnit / 4)
            radius: height / 2
            color: "#b6c3d4"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: Kirigami.Units.gridUnit * 3
            Rectangle {
                height: parent.height
                radius: parent.radius
                color: "#1e293b"
                width: parent.width * Math.min(1, Math.max(0.08, root.stage / 6))
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }

    OpacityAnimator { id: intro; target: content; from: 0; to: 1; duration: 450; easing.type: Easing.OutQuad }
    OpacityAnimator { id: outro; target: track; from: 1; to: 0; duration: 300 }
}
