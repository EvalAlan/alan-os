// The Control Centre's Plasma version check and brightness scale.
import QtQuick
import "../../widgets/Plasma.Flex.Hub/contents/ui/js/version.js" as Version

Item {
    property int failed: 0
    function check(name, got, want) {
        if (got === want) console.log("PASS " + name);
        else { failed++; console.log("FAIL " + name + ": got " + got + ", wanted " + want); }
    }
    Component.onCompleted: {
        check("6.8.4 is at least 6.4", Version.atLeast("6.8.4", 6, 4), true);
        check("6.4.0 is at least 6.4", Version.atLeast("6.4.0", 6, 4), true);
        check("6.10.1 is at least 6.4", Version.atLeast("6.10.1", 6, 4), true);
        check("7.0 is at least 6.4", Version.atLeast("7.0", 6, 4), true);
        check("6.3.6 is not", Version.atLeast("6.3.6", 6, 4), false);
        check("5.27.64 is not", Version.atLeast("5.27.64", 6, 4), false);
        check("empty is not", Version.atLeast("", 6, 4), false);
        check("full", Version.percent(10000, 10000), 100);
        check("half", Version.percent(5000, 10000), 50);
        check("no display", Version.percent(undefined, undefined), 0);
        check("back to the display's own units", Version.fromPercent(25, 10000), 2500);
        check("never fully off", Version.fromPercent(0, 10000), 100);
        check("small ranges stay on", Version.fromPercent(0, 15), 1);
        Qt.exit(failed ? 1 : 0);
    }
}
