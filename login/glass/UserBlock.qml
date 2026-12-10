// SPDX-License-Identifier: GPL-3.0-or-later
// The bottom of the login screen: avatar, name, glass password field and a caption.
// In `handoff` the name, field and caption fade away and a spinner turns where the field was:
// the splash screen starts on exactly that picture, so login -> splash looks like one screen.
// Fixed height, so callers can place it identically on every screen (see placeIn()).
import QtQuick

Item {
    id: root

    property Item backdrop
    property real k: 1.0
    property string avatar
    property string name
    property bool handoff: false
    property string placeholder: "Enter Password"
    property string caption
    property alias password: pill
    signal accepted(string password)

    // Where the block sits on a screen of the given height (bottom edge at 92%).
    function yFor(screenHeight) { return screenHeight * 0.92 - height; }

    width: 360 * k
    height: avatarItem.height + pillArea.height + captionItem.height + 3 * spacing
    readonly property real spacing: 14 * k

    Avatar {
        id: avatarItem
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        k: root.k
        size: 56 * root.k
        backdrop: root.backdrop
        source: root.avatar
        name: root.name
        nameOpacity: root.handoff ? 0 : 1
    }

    Item {
        id: pillArea
        anchors.horizontalCenter: parent.horizontalCenter
        y: avatarItem.height + root.spacing
        width: 210 * root.k
        height: 32 * root.k

        PasswordPill {
            id: pill
            anchors.fill: parent
            k: root.k
            backdrop: root.backdrop
            placeholder: root.placeholder
            opacity: root.handoff ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            onAccepted: pw => root.accepted(pw)
        }

        Spinner {
            anchors.centerIn: parent
            width: 22 * root.k
            height: width
            opacity: root.handoff ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }

    Text {
        id: captionItem
        anchors.horizontalCenter: parent.horizontalCenter
        y: pillArea.y + pillArea.height + root.spacing
        width: 320 * root.k
        height: 2 * 16 * root.k
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignTop
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: root.caption
        opacity: root.handoff ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }
        color: Qt.rgba(1, 1, 1, 0.85)
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.25)
        font.family: "SF Pro Text"
        font.pixelSize: 12 * root.k
    }
}
