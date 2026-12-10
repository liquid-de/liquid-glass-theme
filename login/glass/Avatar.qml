// SPDX-License-Identifier: GPL-3.0-or-later
// Round user picture (or initials on glass when there's none) with the name under it.
import QtQuick
import QtQuick.Effects

Column {
    id: root

    property Item backdrop
    property string source
    property string name
    property real size: 52
    property real k: 1.0
    property bool showName: true
    property real nameOpacity: 1


    spacing: 10 * k

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.size
        height: root.size

        RectangularShadow {
            anchors.fill: parent
            radius: width / 2
            blur: 14
            offset.y: 3
            color: Qt.rgba(0, 0, 0, 0.3)
        }

        GlassPill {
            anchors.fill: parent
            backdrop: root.backdrop
            shadow: false
            visible: picture.status !== Image.Ready
            Text {
                anchors.centerIn: parent
                text: root.name.trim().split(/\s+/).slice(0, 2).map(w => w.charAt(0).toUpperCase()).join("")
                color: "white"
                font.family: "SF Pro Rounded"
                font.weight: Font.DemiBold
                font.pixelSize: root.size * 0.4
            }
        }

        Image {
            id: picture
            anchors.fill: parent
            source: root.source
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            visible: false
            asynchronous: false
        }
        Item {
            id: circle
            anchors.fill: parent
            visible: false
            layer.enabled: true
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
            Rectangle { anchors.fill: parent; radius: width / 2; antialiasing: true }
        }
        MultiEffect {
            anchors.fill: parent
            visible: picture.status === Image.Ready
            source: picture
            maskEnabled: true
            maskSource: circle
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.25)
        }
    }

    Text {
        visible: root.showName
        opacity: root.nameOpacity
        Behavior on opacity { NumberAnimation { duration: 300 } }
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.name
        color: "white"
        font.family: "SF Pro Text"
        font.weight: Font.DemiBold
        font.pixelSize: 15 * root.k
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.25)
    }
}
