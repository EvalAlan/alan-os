// Alan-OS layout: a menu bar on every screen, a floating dock on the primary screen.
// Applied when "Desktop and window layout" is ticked while choosing the Global Theme.
var DOCK_APPS = [   // apps that aren't installed are simply left out of the dock
    "applications:org.kde.dolphin.desktop", "applications:firefox.desktop",
    "applications:org.kde.konsole.desktop", "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
];
// Widgets bundled in widgets/ are installed by install.sh, so always use them.
var BUNDLED = ["org.alanos.menu", "org.kde.windowtitle", "adhe.launchpadPlasma", "zayron.simple.separator", "Plasma.Flex.Hub"];
function has(plugin) { return BUNDLED.indexOf(plugin) >= 0 || knownWidgetTypes.indexOf(plugin) >= 0; }
function set(w, group, values) {
    w.currentConfigGroup = [group];
    for (var k in values) w.writeConfig(k, values[k]);
}

panels().forEach(function (p) { p.remove(); });

for (var s = 0; s < screenCount; s++) {
    var bar = new Panel("org.kde.panel");
    bar.screen = s;
    bar.location = "top";
    bar.height = 30;
    bar.hiding = "none";
    bar.floating = false;
    bar.lengthMode = "fill";
    bar.opacity = "translucent";

    bar.addWidget("org.alanos.menu");   // distro logo + Apple-style system menu
    if (has("org.kde.windowtitle")) {
        var t = bar.addWidget("org.kde.windowtitle");
        set(t, "Appearance", { txt: "%a", txtSameFound: "%a", altTxt: "Desktop", isBold: true,
                               noIcon: true, activityIcon: false, fontSize: 13, lengthKind: 0,
                               firstSpace: 6, lastSpace: 8 });
        // Plasma shows the active app's menus on every screen, so name that app on every screen too
        set(t, "Behavior", { filterByScreen: false });
    }
    bar.addWidget("org.kde.plasma.appmenu");
    bar.addWidget("org.kde.plasma.panelspacer");
    if (s == 0) {
        var tray = bar.addWidget("org.kde.plasma.systemtray");
        // Always show Power (power profile: Power Saver / Balanced / Performance, and sleep blocking)
        set(tray, "General", {
            shownItems: "org.kde.plasma.battery",
            hiddenItems: "org.kde.plasma.clipboard,org.kde.plasma.mediacontroller,org.kde.plasma.volume,org.kde.plasma.bluetooth,org.kde.plasma.brightness,org.kde.kscreen"
        });
        if (has("Plasma.Flex.Hub")) {   // Control Centre: its dark-mode switch flips between the Alan-OS variants
            var hub = bar.addWidget("Plasma.Flex.Hub");
            set(hub, "General", {darkTheme: "org.alanos.desktop", lightTheme: "org.alanos.light.desktop",
                                 usePlasmaDesing: true, labelsToggles: true});
        }
    }
    set(bar.addWidget("org.kde.plasma.digitalclock"), "Appearance",
        { showDate: true, dateDisplayFormat: "BesideTime", dateFormat: "custom", customDateFormat: "ddd MMM d",   // 10 pt is the menus' 13 px on a 96 DPI monitor; the clock goes by physical DPI, so raise it on large screens
          autoFontAndSize: false, fontSize: 10, fontWeight: 400 });
}

var dock = new Panel("org.kde.panel");
dock.screen = 0;
dock.location = "bottom";
dock.height = 62;
dock.floating = true;
dock.alignment = "center";
dock.lengthMode = "fit";
dock.hiding = "dodgewindows";
dock.opacity = "translucent";
if (has("adhe.launchpadPlasma"))
    set(dock.addWidget("adhe.launchpadPlasma"), "General", { icon: "view-app-grid-symbolic" });
var sep = has("zayron.simple.separator") ? "zayron.simple.separator" : "org.kde.plasma.marginsseparator";
dock.addWidget(sep);
set(dock.addWidget("org.kde.plasma.icontasks"), "General",
    { launchers: DOCK_APPS.join(","), iconSpacing: 0, maxStripes: 1, indicateAudioStreams: false });
dock.addWidget(sep);
dock.addWidget("org.kde.plasma.trash");
