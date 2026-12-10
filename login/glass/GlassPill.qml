// SPDX-License-Identifier: GPL-3.0-or-later
// A rounded piece of Liquid Glass: blurred backdrop, a light tint, a lit rim and a specular
// highlight along the top edge.
import QtQuick
import QtQuick.Effects

Item {
    id: root

    property Item backdrop
    property real radius: height / 2
    property color tint: Qt.rgba(1, 1, 1, 0.12)
    property real rimOpacity: 0.28
    property bool shadow: true
    default property alias content: contentItem.data

    RectangularShadow {
        visible: root.shadow
        anchors.fill: parent
        radius: root.radius
        blur: 24
        offset.y: 6
        color: Qt.rgba(0, 0, 0, 0.22)
    }

    Item {
        id: shape
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            antialiasing: true
        }
    }

    GlassMaterial {
        anchors.fill: parent
        backdrop: root.backdrop
        mask: shape
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.tint
    }

    // Specular light on the upper half, fading down.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.20) }
            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.03) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }

    // Rim: bright line, slightly brighter at the top (a second, thinner ring clipped to the top).
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, root.rimOpacity)
    }
    Item {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: parent.height / 2
        clip: true
        Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, root.rimOpacity * 0.9)
        }
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
