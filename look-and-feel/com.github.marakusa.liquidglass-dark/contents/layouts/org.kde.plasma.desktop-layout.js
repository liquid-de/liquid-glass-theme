// Liquid Glass Dark desktop layout.
// Primary screen: the Liquid Shell top bar (it adds its own launcher and notifications widgets).
// Other screens: a slim top bar with just the clock. The dock is the liquid-dock app, started at
// login from ~/.config/autostart, so nothing goes on the bottom edge.
// Without Liquid Shell installed, the primary screen gets a stock Plasma top panel instead.

var TOPBAR = "org.kde.liquidshell.topbar";
var hasTopbar = knownPanelTypes.indexOf(TOPBAR) >= 0 || knownWidgetTypes.indexOf(TOPBAR) >= 0;
var wallpaper = "file://" + userDataPath("data", "wallpapers/LiquidGlassNight/");

function topPanel(type, screen) {
    var panel = new Panel(type);
    panel.screen = screen;
    panel.location = "top";
    panel.height = 32;
    panel.hiding = "none";
    panel.floating = false;
    panel.alignment = "center";
    panel.lengthMode = "fill";
    return panel;
}

for (var screen = 0; screen < screenCount; ++screen) {
    if (screen === 0 && hasTopbar) {
        topPanel(TOPBAR, screen);
    } else if (screen === 0) {
        var panel = topPanel("org.kde.panel", screen);
        var kickoff = panel.addWidget("org.kde.plasma.kickoff");
        kickoff.currentConfigGroup = ["Shortcuts"];
        kickoff.writeConfig("global", "Alt+F1");
        panel.addWidget("org.kde.plasma.appmenu");
        panel.addWidget("org.kde.plasma.panelspacer");
        panel.addWidget("org.kde.plasma.systemtray");
        var clock = panel.addWidget("org.kde.plasma.digitalclock");
        clock.currentConfigGroup = ["Appearance"];
        clock.writeConfig("showDate", false);
    } else {
        var side = topPanel("org.kde.panel", screen);
        var sideClock = side.addWidget("org.kde.plasma.digitalclock");
        sideClock.currentConfigGroup = ["Appearance"];
        sideClock.writeConfig("showDate", false);
    }
}

desktops().forEach(function (desktop) {
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
});
