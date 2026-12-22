#!/bin/bash
# Build Alan-OS (dark) and Alan-OS Light into ./build from the system's Breeze files.
set -euo pipefail
cd "$(dirname "$0")"
source setup/lib.sh
BREEZE=$(system_asset plasma/desktoptheme/default/widgets/panel-background.svgz) ||
    { echo "Missing the installed KDE Plasma Breeze desktop theme." >&2; exit 1; }
BREEZE=${BREEZE%/widgets/panel-background.svgz}
DARK_SCHEME=$(system_asset color-schemes/BreezeDark.colors) ||
    { echo "Missing the installed Breeze Dark color scheme." >&2; exit 1; }
LIGHT_SCHEME=$(system_asset color-schemes/BreezeLight.colors) ||
    { echo "Missing the installed Breeze Light color scheme." >&2; exit 1; }
LOCKSCREEN=${ALANOS_LOCKSCREEN_SRC:-$(system_asset plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml)} &&
    LOCKSCREEN=${LOCKSCREEN%/LockScreenUi.qml} || LOCKSCREEN=
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
rm -rf build; mkdir -p build/color-schemes build/plasma/desktoptheme build/aurorae

variant() {  # palette-file  theme-id  display-name  breeze-colors
  local pal=$1 id=$2 name=$3 breeze=$4
  ( set -a; source "./$pal"; set +a
    SRC=$BREEZE
    OUT=build/plasma/desktoptheme/$id
    cp -r "$SRC" "$OUT"
    python3 -I - "$OUT/metadata.json" "$id" "$name" <<'PY'
import json, sys
p, id_, name = sys.argv[1:4]; d = json.load(open(p)); k = d["KPlugin"]
for key in list(k):
    if key.startswith(("Name", "Description", "Authors")): del k[key]
k.update(Id=id_, Name=name, Description="Slate glass bars and dock with dot indicators",
         Authors=[{"Name": "Alan-OS contributors"}], Version="1.1")
json.dump(d, open(p, "w"), indent=4)
PY
    for sub in "" translucent/ opaque/ solid/; do
      panel="$SRC/${sub}widgets/panel-background.svgz"
      [[ -f $panel ]] || panel="$SRC/widgets/panel-background.svgz"
      mkdir -p "$OUT/${sub}widgets"
      zcat "$panel" > "$TMP/in.svg"
      python3 -I src/dock.py "$TMP/in.svg" "$TMP/out.svg" "$BAR_OPACITY"
      gzip -9 -c "$TMP/out.svg" > "$OUT/${sub}widgets/panel-background.svgz"
    done
    # popups (calendar, tray, notifications, OSD) and tooltips: rounded slate glass like the dock
    for f in dialogs/background widgets/tooltip; do
      for sub in "" translucent/ solid/; do
        [[ -f "$SRC/$sub$f.svgz" ]] || continue
        op=1; [[ $sub == translucent/ ]] && op=$DIALOG_OPACITY
        r=$DIALOG_RADIUS; [[ $f == widgets/tooltip ]] && r=$TOOLTIP_RADIUS
        zcat "$SRC/$sub$f.svgz" > "$TMP/p.svg"
        python3 -I src/popups.py "$TMP/p.svg" "$TMP/p2.svg" "$op" "$r" 6
        gzip -9 -c "$TMP/p2.svg" > "$OUT/$sub$f.svgz"
      done
    done
    zcat "$SRC/widgets/tasks.svgz" > "$TMP/t.svg"
    python3 -I src/tasks.py "$TMP/t.svg" "$TMP/t2.svg"
    gzip -9 -c "$TMP/t2.svg" > "$OUT/widgets/tasks.svgz"
    python3 -I src/colors.py "$breeze" "build/color-schemes/$id.colors" "$name"
    python3 -I src/aurorae.py "build/aurorae/$id" "$id" "$name"
    python3 -I src/terminals.py build/terminals "$name" "$id"
    base=WhiteSur-dark; [[ $VARIANT == light ]] && base=WhiteSur-light
    python3 -I src/icons.py "build/icons/$id" "$name" "$base"
    # the distro logo as start-here/distributor-logo, inside the built theme: without it WhiteSur's
    # Apple logo shows (Crystal Dock's Applications button) until install.sh's logo step runs
    python3 -I setup/logo.py --icons build/icons ||
      echo "Skipping the distro logo in the icon theme; install.sh adds it." >&2
    # lock screen: restyled copy of Plasma's; on any mismatch keep the stock one
    if [[ -n $LOCKSCREEN ]]; then
      python3 -I src/lockscreen.py "$LOCKSCREEN" "build/lockscreen/$id" ||
        echo "Skipping the Alan-OS lock screen; the stock Plasma one stays in use." >&2
    fi
  )
}
variant palette.env       AlanOS      "Alan-OS"       "$DARK_SCHEME"
variant palette-light.env AlanOSLight "Alan-OS Light" "$LIGHT_SCHEME"
python3 -I src/sysdisplay.py palette.env palette-light.env build/sysdisplay/SysPalette.qml
echo "Built into $(pwd)/build"
