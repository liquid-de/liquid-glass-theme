// SPDX-License-Identifier: GPL-3.0-or-later
// A small glass popup menu. `items` is a list of { text, action } (falsy entries are skipped).
import QtQuick

Item {
    id: root

    property Item backdrop
    property real k: 1.0
    property var items: []
    property bool open: false
    readonly property var shown: items.filter(i => i)

    width: 190 * k
    height: column.implicitHeight + 12 * k
    visible: opacity > 0
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120 } }

    GlassPill {
        anchors.fill: parent
        backdrop: root.backdrop
        radius: 14 * root.k
        tint: Qt.rgba(0.1, 0.1, 0.12, 0.35)
    }

    Column {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: 6 * root.k
        }
        Repeater {
            model: root.shown
            Rectangle {
                required property var modelData
                width: column.width
                height: 30 * root.k
                radius: 8 * root.k
                color: area.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : "transparent"
                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 10 * root.k
                        verticalCenter: parent.verticalCenter
                    }
                    text: modelData.text
                    color: "white"
                    font.family: "SF Pro Text"
                    font.pixelSize: 14 * root.k
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.open = false;
                        modelData.action();
                    }
                }
            }
        }
    }
}
