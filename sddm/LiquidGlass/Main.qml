// SPDX-License-Identifier: GPL-3.0-or-later
// Liquid Glass login screen for SDDM: the macOS layout (date and glass clock at the top, your
// picture, a glass password field and a caption at the bottom, keyboard layout / session /
// power top right), in the same components as the Liquid Glass lock screen.
// After a successful login it fades to the "handoff" picture the splash screen starts on.
import QtQuick
import QtQuick.Window

import "glass"

Item {
    id: root

    width: Screen.width
    height: Screen.height

    readonly property real s: Math.max(0.6, Math.min(width / 1600, height / 1000))
    // SDDM opens one view per screen; the login controls go on one of them. SDDM's own idea of
    // the primary screen is just the first output KWin announced, so the installer writes the
    // desktop's primary monitor (its connector, e.g. DP-3) to theme.conf.user as primaryScreen.
    // If that monitor isn't connected, fall back to SDDM's choice.
    readonly property string wantedScreen: config.primaryScreen || ""
    readonly property bool wantedConnected: wantedScreen !== ""
        && Qt.application.screens.some(sc => sc.name === wantedScreen)
    readonly property bool isPrimary: wantedConnected
        ? Screen.name === wantedScreen
        : (typeof primaryScreen === "undefined" || primaryScreen)
    property bool handoff: false
    property string message
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0

    // userModel / sessionModel as plain arrays
    property var users: []
    property var sessions: []
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    readonly property var user: users.length > 0 ? users[Math.min(userIndex, users.length - 1)] : null

    Instantiator {
        model: userModel
        delegate: QtObject {
            required property int index
            required property string name
            required property string realName
            required property string icon
            Component.onCompleted: {
                const list = root.users.slice();
                list[index] = { name: name, realName: realName || name, icon: icon };
                root.users = list;
            }
        }
    }
    Instantiator {
        model: sessionModel
        delegate: QtObject {
            required property int index
            required property string name
            Component.onCompleted: {
                const list = root.sessions.slice();
                list[index] = name;
                root.sessions = list;
            }
        }
    }

    function iconUrl(path) {
        if (!path) {
            return "";
        }
        return path.indexOf("://") >= 0 ? path : "file://" + path;
    }

    function login(password) {
        if (!root.user) {
            return;
        }
        block.password.busy = true;
        root.message = "";
        sddm.login(root.user.name, password, root.sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            block.password.busy = false;
            block.password.clear();
            block.password.shake();
            block.password.input.forceActiveFocus();
            root.message = qsTr("Incorrect password. Try again.");
        }
        function onLoginSucceeded() {
            root.handoff = true;
        }
        function onInformationMessage(message) {
            root.message = message;
        }
    }

    Image {
        id: background
        anchors.fill: parent
        source: {
            const bg = config.background || "background.jpg";
            return bg.indexOf("/") === 0 ? "file://" + bg : Qt.resolvedUrl(bg);
        }
        sourceSize.width: Math.max(root.width, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
    }

    // A light darkening at the top and bottom keeps white text readable on any picture
    // (the same as on the lock screen; the splash draws it too).
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.18) }
            GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.22) }
        }
    }

    Clock {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.1
        k: root.s
        backdrop: background
        opacity: root.handoff ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }

    UserBlock {
        id: block
        visible: root.isPrimary && root.user !== null
        anchors.horizontalCenter: parent.horizontalCenter
        y: yFor(parent.height)
        k: root.s
        backdrop: background
        handoff: root.handoff
        name: root.user ? root.user.realName : ""
        avatar: root.user ? root.iconUrl(root.user.icon) : ""
        placeholder: qsTr("Enter Password")
        caption: {
            if (keyboard.capsLock) {
                return root.message ? root.message + " • " + qsTr("Caps Lock is on") : qsTr("Caps Lock is on");
            }
            return root.message || qsTr("Your password is required to log in");
        }
        onAccepted: pw => root.login(pw)
        // the screen with the login controls takes the keyboard (SDDM activates the first one)
        function takeFocus() {
            if (root.isPrimary) {
                if (root.Window.window) {
                    root.Window.window.requestActivate();
                }
                password.input.forceActiveFocus();
            }
        }
        Component.onCompleted: Qt.callLater(takeFocus)
        Connections {
            target: root
            function onIsPrimaryChanged() { block.takeFocus(); }
        }

        Keys.onPressed: event => {
            if (password.text.length > 0 || root.users.length < 2) {
                return;
            }
            if (event.key === Qt.Key_Left) {
                root.userIndex = (root.userIndex + root.users.length - 1) % root.users.length;
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                root.userIndex = (root.userIndex + 1) % root.users.length;
                event.accepted = true;
            }
        }
    }

    // Other users: small avatars under the field; click one to switch.
    Row {
        id: otherUsers
        visible: root.isPrimary && root.users.length > 1
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: block.bottom
        anchors.topMargin: 4 * root.s
        spacing: 18 * root.s
        opacity: root.handoff ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }
        Repeater {
            model: root.users
            Item {
                id: other
                required property var modelData
                required property int index
                visible: index !== root.userIndex
                width: otherAvatar.width
                height: otherAvatar.height
                Avatar {
                    id: otherAvatar
                    k: root.s * 0.8
                    size: 34 * root.s
                    backdrop: background
                    name: other.modelData.realName
                    source: root.iconUrl(other.modelData.icon)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.userIndex = other.index;
                        root.message = "";
                        block.password.clear();
                        block.password.input.forceActiveFocus();
                    }
                }
            }
        }
    }

    // Top right: keyboard layout, session, power.
    Row {
        id: status
        visible: root.isPrimary
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 10 * root.s
            rightMargin: 14 * root.s
        }
        spacing: 6 * root.s
        opacity: root.handoff ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }

        StatusButton {
            k: root.s
            visible: keyboard.layouts.length > 1
            text: visible ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
            onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
        }
        StatusButton {
            k: root.s
            visible: config.showSessions !== "false" && root.sessions.length > 1
            text: root.sessions[root.sessionIndex] || ""
            onClicked: {
                powerMenu.open = false;
                sessionMenu.open = !sessionMenu.open;
            }
        }
        StatusButton {
            k: root.s
            iconName: "system-shutdown-symbolic"
            onClicked: {
                sessionMenu.open = false;
                powerMenu.open = !powerMenu.open;
            }
        }
    }

    GlassMenu {
        id: sessionMenu
        anchors {
            top: status.bottom
            right: parent.right
            topMargin: 6 * root.s
            rightMargin: 14 * root.s
        }
        k: root.s
        width: 240 * root.s
        backdrop: background
        items: root.sessions.map((name, i) => ({
            text: (i === root.sessionIndex ? "✓  " : "     ") + name,
            action: () => root.sessionIndex = i
        }))
    }

    GlassMenu {
        id: powerMenu
        anchors {
            top: status.bottom
            right: parent.right
            topMargin: 6 * root.s
            rightMargin: 14 * root.s
        }
        k: root.s
        backdrop: background
        items: [
            sddm.canSuspend && { text: qsTr("Sleep"), action: () => sddm.suspend() },
            sddm.canReboot && { text: qsTr("Restart"), action: () => sddm.reboot() },
            sddm.canPowerOff && { text: qsTr("Shut Down"), action: () => sddm.powerOff() }
        ]
    }

    // Clicking anywhere else closes the menus.
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            powerMenu.open = false;
            sessionMenu.open = false;
            block.password.input.forceActiveFocus();
        }
    }
}
