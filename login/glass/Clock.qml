// SPDX-License-Identifier: GPL-3.0-or-later
// macOS-style lock clock: the date, then the time in large glass numerals.
import QtQuick

Column {
    id: root

    property Item backdrop
    property real k: 1.0
    property date now: new Date()
    // The locale's long date without the year: "Thursday, December 10", "torstai 10. joulukuuta".
    readonly property string dateFormat: Qt.locale().dateFormat(Locale.LongFormat)
        .replace(/[\s,.\/-]*y+[\s,.\/年-]*/g, " ").replace(/^[\s,]+|[\s,]+$/g, "").replace(/\s{2,}/g, " ")
    readonly property bool use24h: Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().indexOf("a") < 0

    spacing: -8 * k

    Timer {
        // tick on the minute boundary, then every minute
        interval: 60000 - (root.now.getSeconds() * 1000 + root.now.getMilliseconds())
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.locale().toString(root.now, root.dateFormat)
        // translucent, so the wallpaper's colour shows through, as on macOS
        color: Qt.rgba(1, 1, 1, 0.55)
        font.family: "SF Pro Display"
        font.weight: Font.DemiBold
        font.pixelSize: 26 * root.k
    }

    GlassText {
        anchors.horizontalCenter: parent.horizontalCenter
        backdrop: root.backdrop
        text: Qt.locale().toString(root.now, root.use24h ? "H:mm" : "h:mm")
        font.family: "SF Pro Rounded"
        font.weight: Font.Bold
        font.pixelSize: 150 * root.k
        font.letterSpacing: -2 * root.k
    }
}
