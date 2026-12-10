// SPDX-License-Identifier: GPL-3.0-or-later
// macOS-style spinner: twelve spokes, the bright one going round.
import QtQuick

Item {
    id: root

    property bool running: visible
    property color color: "white"
    property int step: 0

    implicitWidth: 20
    implicitHeight: 20

    Timer {
        interval: 83
        running: root.running
        repeat: true
        onTriggered: root.step = (root.step + 1) % 12
    }

    Repeater {
        model: 12
        Item {
            required property int index
            anchors.fill: parent
            rotation: index * 30
            Rectangle {
                x: (root.width - width) / 2
                y: 0
                width: Math.max(1.5, root.width * 0.09)
                height: root.height * 0.28
                radius: width / 2
                color: root.color
                opacity: 1.0 - 0.8 * (((root.step - index + 12) % 12) / 11)
            }
        }
    }
}
