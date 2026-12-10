// SPDX-License-Identifier: GPL-3.0-or-later
// Liquid Glass splash screen. It opens on exactly the picture the Liquid Glass login screen
// ends on (wallpaper, your picture, a spinner where the password field was), so logging in
// reads as one screen; when Plasma is ready KWin fades it out into the desktop.
import QtQuick
import QtCore

import "glass"

Item {
    id: root

    property int stage

    readonly property real s: Math.max(0.6, Math.min(width / 1600, height / 1000))
    readonly property string home: StandardPaths.writableLocation(StandardPaths.HomeLocation).toString()
    readonly property string userName: home.substring(home.lastIndexOf("/") + 1)

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    Image {
        id: background
        anchors.fill: parent
        // The login screen's picture: the Liquid Glass wallpaper, else the old splash background.
        source: {
            const found = StandardPaths.locate(StandardPaths.GenericDataLocation,
                "wallpapers/LiquidGlassNight/contents/images/7396x3900.jpg");
            return found.toString() !== "" ? found : "images/background.png";
        }
        sourceSize.width: Math.max(root.width, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.18) }
            GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.22) }
        }
    }

    UserBlock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: yFor(root.height)
        k: root.s
        backdrop: background
        handoff: true
        name: root.userName
        avatar: "file:///var/lib/AccountsService/icons/" + encodeURIComponent(root.userName)
        password.enabled: false
    }
}
