// SPDX-License-Identifier: GPL-3.0-or-later
// The glass password field: "Enter Password", dots, a round arrow button once something is
// typed, a spinner while checking, and a shake when the password is wrong.
import QtQuick

Item {
    id: root

    property Item backdrop
    property real k: 1.0
    property string placeholder: "Enter Password"
    property bool busy: false
    // false: shown but idle (no blinking cursor, so an idle screen doesn't keep redrawing)
    property bool active: true
    property alias text: input.text
    property alias input: input
    signal accepted(string password)

    implicitWidth: 210 * k
    implicitHeight: 32 * k

    function clear() { input.text = ""; }
    function shake() { shakeAnimation.restart(); }
    function submit() {
        if (!busy && input.text.length > 0) {
            root.accepted(input.text);
        }
    }

    GlassPill {
        id: pill
        width: parent.width
        height: parent.height
        backdrop: root.backdrop

        // Text cursor anywhere over the field; the arrow button above it shows a hand. Takes no
        // clicks, so they still reach the text input.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            cursorShape: Qt.IBeamCursor
        }

        TextInput {
            id: input
            anchors {
                left: parent.left
                right: button.left
                leftMargin: 14 * root.k
                rightMargin: 6 * root.k
                verticalCenter: parent.verticalCenter
            }
            focus: true
            enabled: !root.busy
            echoMode: TextInput.Password
            passwordCharacter: "●"
            passwordMaskDelay: 0
            color: "white"
            selectionColor: Qt.rgba(1, 1, 1, 0.35)
            selectedTextColor: "white"
            font.family: "SF Pro Text"
            font.pixelSize: (echoMode === TextInput.Password && text.length > 0 ? 10 : 14) * root.k
            font.letterSpacing: text.length > 0 ? 2 * root.k : 0
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            cursorVisible: activeFocus && !root.busy && root.active
            cursorDelegate: Rectangle {
                width: 1.5
                color: "white"
                visible: input.cursorVisible
                SequentialAnimation on opacity {
                    running: input.cursorVisible
                    loops: Animation.Infinite
                    NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutQuad }
                }
            }
            onAccepted: root.submit()

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: input.text.length === 0 && !input.preeditText
                text: root.placeholder
                color: Qt.rgba(1, 1, 1, 0.6)
                font.family: "SF Pro Text"
                font.pixelSize: 14 * root.k
            }
        }

        Item {
            id: button
            anchors {
                right: parent.right
                rightMargin: 4 * root.k
                verticalCenter: parent.verticalCenter
            }
            width: parent.height - 8 * root.k
            height: width

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.rgba(1, 1, 1, mouse.pressed ? 0.45 : 0.28)
                opacity: input.text.length > 0 && !root.busy ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
                // arrow
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d");
                        const w = width, h = height;
                        c.reset();
                        c.strokeStyle = "white";
                        c.lineWidth = Math.max(1.5, w * 0.1);
                        c.lineCap = "round";
                        c.lineJoin = "round";
                        c.beginPath();
                        c.moveTo(w * 0.28, h * 0.5);
                        c.lineTo(w * 0.72, h * 0.5);
                        c.moveTo(w * 0.52, h * 0.3);
                        c.lineTo(w * 0.72, h * 0.5);
                        c.lineTo(w * 0.52, h * 0.7);
                        c.stroke();
                    }
                }
            }
            Spinner {
                anchors.centerIn: parent
                width: parent.width * 0.8
                height: width
                visible: root.busy
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                enabled: input.text.length > 0
                cursorShape: Qt.PointingHandCursor
                onClicked: root.submit()
            }
        }
    }

    SequentialAnimation {
        id: shakeAnimation
        readonly property real d: 14 * root.k
        NumberAnimation { target: pill; property: "x"; to: -shakeAnimation.d; duration: 50 }
        NumberAnimation { target: pill; property: "x"; to: shakeAnimation.d; duration: 70 }
        NumberAnimation { target: pill; property: "x"; to: -shakeAnimation.d * 0.7; duration: 70 }
        NumberAnimation { target: pill; property: "x"; to: shakeAnimation.d * 0.5; duration: 70 }
        NumberAnimation { target: pill; property: "x"; to: -shakeAnimation.d * 0.25; duration: 60 }
        NumberAnimation { target: pill; property: "x"; to: 0; duration: 50 }
    }
}
