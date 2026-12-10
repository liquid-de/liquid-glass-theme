// SPDX-License-Identifier: GPL-3.0-or-later
// A top-right status item (keyboard layout, power...): an icon and/or short text that lights
// up under the pointer.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root

    property real k: 1.0
    property string iconName
    property string text
    signal clicked()

    implicitHeight: 26 * k
    implicitWidth: row.implicitWidth + 12 * k
    radius: 7 * k
    color: area.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : "transparent"

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5 * root.k
        Text {
            visible: root.text.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: "white"
            font.family: "SF Pro Text"
            font.weight: Font.DemiBold
            font.pixelSize: 13 * root.k
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.2)
        }
        Kirigami.Icon {
            visible: root.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 16 * root.k
            height: width
            source: root.iconName
            color: "white"
            isMask: true
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
