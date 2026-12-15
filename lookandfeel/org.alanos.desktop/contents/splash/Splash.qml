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
        GradientStop { position: 0.0; color: "#283444" }
        GradientStop { position: 1.0; color: "#0f172a" }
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
            source: "images/logo-white.svg"
            sourceSize.width: size
            sourceSize.height: size
            asynchronous: true
        }

        Rectangle {   // progress track
            id: track
            width: Kirigami.Units.gridUnit * 11
            height: Math.round(Kirigami.Units.gridUnit / 4)
            radius: height / 2
            color: "#3a4658"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: Kirigami.Units.gridUnit * 3
            Rectangle {
                height: parent.height
                radius: parent.radius
                color: "#e2e8f0"
                width: parent.width * Math.min(1, Math.max(0.08, root.stage / 6))
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }

    OpacityAnimator { id: intro; target: content; from: 0; to: 1; duration: 450; easing.type: Easing.OutQuad }
    OpacityAnimator { id: outro; target: track; from: 1; to: 0; duration: 300 }
}
