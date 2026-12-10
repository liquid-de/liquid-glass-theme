// SPDX-License-Identifier: GPL-3.0-or-later
// The lock screen: date and glass clock at the top, the user, a glass password field and a
// status line at the bottom, keyboard layout / battery / power menu top right.
// Authentication follows Plasma's own LockScreenUi.qml (plasma-desktop shell package).
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.private.sessions
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.workspace.components as PW
import org.kde.breeze.components as Breeze

import "glass"

Item {
    id: ui

    readonly property real s: Math.max(0.6, Math.min(width / 1600, height / 1000))
    // Whether the selected authenticator prompts at all (false: fingerprint/smartcard only).
    property bool expectingPrompt: true
    property bool showPrompt: false
    property string pendingPassword
    property bool passwordless: false // no password needed: show an Unlock button instead

    // What the glass shows through: this screen's wallpaper. kscreenlocker parents each
    // screen's wallpaper item to that screen's root (our LockScreen); the global `wallpaper`
    // name can point at another screen's, which renders black here.
    readonly property Item backdrop: {
        const kids = root.children;
        for (let i = 0; i < kids.length; ++i) {
            if (kids[i] !== ui) {
                return kids[i];
            }
        }
        return null;
    }

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    function handleMessage(msg) {
        if (!msg) {
            return;
        }
        if (!root.notification) {
            root.notification = msg;
        } else if (root.notification.includes(msg)) {
            root.notificationRepeated();
        } else {
            root.notification += "\n" + msg;
        }
        lockRoot.uiVisible = true;
    }

    Connections {
        target: authenticator
        // pamTimeout only exists in some kscreenlocker versions
        ignoreUnknownSignals: true
        function onFailed(kind) {
            if (kind != 0) { // the noninteractive authenticators report on their own
                return;
            }
            ui.handleMessage(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed"));
            bottom.password.busy = false;
            busyTimeout.stop();
            bottom.password.shake();
            root.clearPassword();
            authenticator.startAuthenticating();
            notificationRemoveTimer.restart();
        }
        function onSucceeded() {
            // stops all pending authentication, preventing timeouts
            authenticator.stopAuthenticating();
            if (!ui.expectingPrompt || authenticator.hadPrompt) {
                Qt.quit();
            } else {
                ui.passwordless = true;
            }
        }
        function onInfoMessageChanged() { ui.handleMessage(authenticator.infoMessage); }
        function onErrorMessageChanged() { ui.handleMessage(authenticator.errorMessage); }
        function onPromptChanged() { ui.handleMessage(authenticator.prompt); }
        function onPromptForSecretChanged() {
            bottom.password.input.forceActiveFocus();
            if (ui.showPrompt) {
                ui.handleMessage(authenticator.promptForSecret);
            }
        }
        function onPamTimeoutChanged() {
            if (!authenticator.pamTimeout && ui.pendingPassword.length > 0) {
                authenticator.respond(ui.pendingPassword);
                ui.pendingPassword = "";
            }
        }
        function onNoninteractiveError(kind, auth) {
            ui.handleMessage(auth.errorMessage);
        }
    }

    // Picks the authenticator the same way Plasma's lock screen does (the checked one).
    Instantiator {
        model: ScreenLocker.AuthenticatorModel
        delegate: QtObject {
            required property int type
            required property bool expectingPrompt
            required property bool showPrompt
            Component.onCompleted: {
                if (authenticator.authenticator === type) {
                    ui.expectingPrompt = expectingPrompt;
                    ui.showPrompt = showPrompt;
                }
            }
        }
    }

    SessionManagement { id: sessionManagement }
    KeyboardIndicator.KeyState { id: capsLock; key: Qt.Key_CapsLock }

    Connections {
        target: sessionManagement
        function onAboutToSuspend() { root.clearPassword(); }
    }

    // If the password checker wasn't ready yet (right after locking) the answer never comes:
    // give the field back after a few seconds instead of spinning forever.
    Timer {
        id: busyTimeout
        interval: 4000
        onTriggered: {
            bottom.password.busy = false;
            bottom.password.input.forceActiveFocus();
            authenticator.startAuthenticating();
            ui.handleMessage(i18n("Press Enter to try again"));
            notificationRemoveTimer.restart();
        }
    }

    Timer {
        id: notificationRemoveTimer
        interval: 3000
        onTriggered: root.notification = ""
    }

    MouseArea {
        id: lockRoot

        property bool uiVisible: false
        property bool seenPositionChange: false
        readonly property bool blockUI: containsMouse && (bottom.password.text.length > 0 || powerMenu.open)

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        onPressed: {
            uiVisible = true;
            powerMenu.open = false;
        }
        onPositionChanged: {
            uiVisible = seenPositionChange;
            seenPositionChange = true;
        }
        onUiVisibleChanged: {
            if (uiVisible) {
                Window.window.requestActivate();
                bottom.password.input.forceActiveFocus();
                fadeoutTimer.restart();
                authenticator.startAuthenticating();
            } else {
                authenticator.stopAuthenticating();
            }
        }
        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.stop();
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }

        // heartbeat keeping the backend active while visible
        Timer {
            interval: 1000
            running: !authenticator.unlocked && lockRoot.uiVisible
            repeat: true
            onTriggered: authenticator.startAuthenticating()
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: {
                if (!lockRoot.blockUI) {
                    lockRoot.uiVisible = false;
                    powerMenu.open = false;
                }
            }
        }

        ScreenLocker.ActiveScreenMonitor {
            lockscreenState: ScreenLocker.LockscreenState
            window: lockRoot.Window.window
            onActiveChanged: {
                if (!active) {
                    lockRoot.uiVisible = false;
                }
            }
        }

        Keys.onEscapePressed: {
            // Escape makes kscreenlocker turn the screen off: hide the prompt
            if (uiVisible) {
                uiVisible = false;
                root.clearPassword();
            }
        }
        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }

        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

        // A slight darkening at the top and bottom keeps white text readable on any wallpaper.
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
            visible: config.alwaysShowClock !== false && (!config.hideClockWhenIdle || lockRoot.uiVisible)
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.1
            k: ui.s
            backdrop: ui.backdrop
        }

        UserBlock {
            id: bottom
            anchors.horizontalCenter: parent.horizontalCenter
            y: yFor(parent.height)
            k: ui.s
            backdrop: ui.backdrop
            name: kscreenlocker_userName
            avatar: kscreenlocker_userImage !== ""
                ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/") : ""
            placeholder: i18nd("plasma_lookandfeel_org.kde.lookandfeel", "Enter Password")
            caption: {
                const parts = [];
                if (capsLock.locked) {
                    parts.push(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Caps Lock is on"));
                }
                if (root.notification) {
                    parts.push(root.notification);
                }
                if (parts.length === 0) {
                    if (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint) {
                        return i18n("Touch the fingerprint reader or enter your password");
                    }
                    if (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Smartcard) {
                        return i18n("Insert your smartcard or enter your password");
                    }
                    return i18n("Your password is required to unlock");
                }
                return parts.join(" • ");
            }
            onAccepted: pw => {
                bottom.password.busy = true;
                busyTimeout.restart();
                if (authenticator.pamTimeout) {
                    ui.pendingPassword = pw;
                } else {
                    authenticator.respond(pw);
                }
            }
        }

        Binding {
            target: bottom.password
            property: "active"
            value: lockRoot.uiVisible
        }
        Binding {
            target: bottom.password
            property: "visible"
            value: !ui.passwordless
        }
        Binding {
            target: bottom.password
            property: "text"
            value: PasswordSync.password
            when: !bottom.password.input.activeFocus
        }
        Connections {
            target: bottom.password.input
            function onTextChanged() { PasswordSync.password = bottom.password.text; }
        }
        Connections {
            target: root
            function onClearPassword() {
                bottom.password.input.forceActiveFocus();
                bottom.password.text = "";
                PasswordSync.password = "";
            }
            function onNotificationRepeated() { bottom.password.shake(); }
        }

        // passwordless account: an Unlock button where the field was
        GlassPill {
            visible: ui.passwordless
            parent: bottom.password.parent
            anchors.fill: parent
            backdrop: ui.backdrop
            focus: visible
            onVisibleChanged: if (visible) forceActiveFocus()
            Keys.onReturnPressed: Qt.quit()
            Keys.onEnterPressed: Qt.quit()
            Text {
                anchors.centerIn: parent
                text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button no-password unlock", "Unlock")
                color: "white"
                font.family: "SF Pro Text"
                font.pixelSize: 14 * ui.s
            }
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        }

        // top right: keyboard layout, battery, power
        Row {
            id: status
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 10 * ui.s
                rightMargin: 14 * ui.s
            }
            spacing: 6 * ui.s
            opacity: lockRoot.uiVisible ? 1 : 0.85

            StatusButton {
                id: layoutButton
                k: ui.s
                implicitHeight: 26 * ui.s
                visible: layoutSwitcher.hasMultipleKeyboardLayouts
                text: layoutSwitcher.layoutNames.shortName.toUpperCase()
                onClicked: layoutSwitcher.keyboardLayout.switchToNextLayout()
                PW.KeyboardLayoutSwitcher {
                    id: layoutSwitcher
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                }
            }
            Breeze.Battery {
                anchors.verticalCenter: parent.verticalCenter
                fontSize: 10
            }
            StatusButton {
                k: ui.s
                implicitHeight: 26 * ui.s
                iconName: "system-shutdown-symbolic"
                visible: powerMenu.shown.length > 0
                onClicked: {
                    powerMenu.open = !powerMenu.open;
                    lockRoot.uiVisible = true;
                }
            }
        }

        GlassMenu {
            id: powerMenu
            anchors {
                top: status.bottom
                right: parent.right
                topMargin: 6 * ui.s
                rightMargin: 14 * ui.s
            }
            backdrop: ui.backdrop
            k: ui.s
            width: 190 * ui.s
            items: [
                sessionManagement.canSuspend && {
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Slee&p").replace("&", ""),
                    action: () => sessionManagement.suspend()
                },
                sessionManagement.canHibernate && {
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "&Hibernate").replace("&", ""),
                    action: () => sessionManagement.hibernate()
                },
                sessionManagement.canSwitchUser && {
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Switch &User").replace("&", ""),
                    action: () => sessionManagement.switchUser()
                }
            ]
        }

        Loader {
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Kirigami.Units.gridUnit
            }
        }
    }
}
