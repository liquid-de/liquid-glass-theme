// SPDX-License-Identifier: GPL-3.0-or-later
// Stand-ins for what SDDM gives a theme (sddm, userModel, sessionModel, keyboard, config), so
// tools/preview.sh can show the login screen without SDDM. The password "test" logs in.
import QtQuick
import QtQuick.Window

Window {
    id: win
    visible: true
    visibility: Window.FullScreen
    color: "black"

    // qml6 Mock.qml -- THEME_DIR [USER_NAME [AVATAR_PATH]]
    Component.onCompleted: console.log("mock users", userModel.count)
    readonly property var args: {
        const a = Qt.application.arguments;
        const i = a.indexOf("--");
        return i >= 0 ? a.slice(i + 1) : [];
    }
    property string themeDir: args[0] || "."
    property bool primaryScreen: true

    property QtObject sddm: QtObject {
        signal loginFailed()
        signal loginSucceeded()
        signal informationMessage(string message)
        property bool canSuspend: true
        property bool canReboot: true
        property bool canPowerOff: true
        property bool canHibernate: false
        property string hostName: "preview"
        function login(user, password, session) {
            console.log("login", user, "session", session);
            loginTimer.ok = password === "test";
            loginTimer.start();
        }
        function suspend() { console.log("suspend"); }
        function reboot() { console.log("reboot"); }
        function powerOff() { console.log("powerOff"); }
    }
    Timer {
        id: loginTimer
        property bool ok
        interval: 700
        onTriggered: ok ? win.sddm.loginSucceeded() : win.sddm.loginFailed()
    }

    property ListModel userModel: ListModel {
        property int lastIndex: 0
        Component.onCompleted: {
            append({ name: "user", realName: win.args[1] || "Preview User", icon: win.args[2] || "" });
            append({ name: "guest", realName: "Guest", icon: "" });
        }
    }
    property ListModel sessionModel: ListModel {
        property int lastIndex: 0
        ListElement { name: "Plasma (Wayland)" }
        ListElement { name: "Plasma (X11)" }
    }
    property QtObject keyboard: QtObject {
        property var layouts: [{ shortName: "fi", longName: "Finnish" }, { shortName: "us", longName: "English (US)" }]
        property int currentLayout: 0
        property bool capsLock: false
    }
    property QtObject config: QtObject {
        property string background: "background.jpg"
        property string showSessions: "true"
        property string primaryScreen: ""
    }

    // qml6 Mock.qml --autologin -- ...: log in with "test" after two seconds, to see the handoff.
    Timer {
        interval: 2000
        running: Qt.application.arguments.indexOf("--autologin") >= 0
        onTriggered: loader.item.login("test")
    }

    Loader {
        id: loader
        anchors.fill: parent
        source: "file://" + win.themeDir + "/Main.qml"
        focus: true
    }
}
