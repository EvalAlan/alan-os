#!/bin/bash
# Alan-OS System Display: put the live system readout on the right-most monitor's desktop.
#   setup/sysdisplay.sh             add it (once), filling that screen
#   setup/sysdisplay.sh --dry-run   show the Plasma script without running it
#   setup/sysdisplay.sh undo        remove it from every desktop
# Change the style with right-click on it > Configure System Display > Style.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
UNDO=0 DRY=0
for a in "$@"; do case $a in
  undo) UNDO=1 ;; --dry-run|-n) DRY=1 ;;
  *) echo "unknown option: $a" >&2; exit 2 ;;
esac; done

ID=org.alanos.sysdisplay
if ((UNDO)); then
  JS='var n = 0;
desktops().forEach(function (d) { d.widgets("'$ID'").forEach(function (w) { w.remove(); n++; }); });
print(n ? "Removed the System Display." : "The System Display was not on any desktop.");'
else
  # The checks run inside Plasma so they see the live screen layout.
  JS='var ds = desktops();
// Count connected screens, not desktops: a switched-off monitor keeps its desktop, and
// every screen then reports position 0, so "right-most" would be a guess.
if (screenCount < 2 || ds.length < 2) {
  print("Only one screen is connected right now: nothing to do. Turn the others on and run it again.");
} else if (ds.some(function (d) { return d.widgets("'$ID'").length > 0; })) {
  print("The System Display is already on a desktop. Run setup/sysdisplay.sh undo first to move it.");
} else {
  var best = ds[0];
  ds.forEach(function (d) { if (screenGeometry(d.screen).x > screenGeometry(best.screen).x) best = d; });
  var g = screenGeometry(best.screen);
  best.addWidget("'$ID'", 0, 0, g.width, g.height);
  print("Added to the right monitor. Right-click it > Configure to pick a style.");
}'
fi

if ((DRY)); then
  printf 'Would run in Plasma:\n%s\n' "$JS"
  exit 0
fi
alanos_qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS"
echo
