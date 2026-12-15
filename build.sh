#!/bin/bash
# Build Alan-OS (dark) and Alan-OS Light into ./build from the system's Breeze files.
set -euo pipefail
cd "$(dirname "$0")"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
rm -rf build; mkdir -p build/color-schemes build/plasma/desktoptheme build/aurorae

variant() {  # palette-file  theme-id  display-name  breeze-colors
  local pal=$1 id=$2 name=$3 breeze=$4
  ( set -a; source "./$pal"; set +a
    SRC=/usr/share/plasma/desktoptheme/default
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
      zcat "$SRC/${sub}widgets/panel-background.svgz" > "$TMP/in.svg"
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
    python3 -I src/colors.py "/usr/share/color-schemes/$breeze.colors" "build/color-schemes/$id.colors" "$name"
    python3 -I src/aurorae.py "build/aurorae/$id" "$id" "$name"
    python3 -I src/terminals.py build/terminals "$name" "$id"
    base=WhiteSur-dark; [[ $VARIANT == light ]] && base=WhiteSur-light
    python3 -I src/icons.py "build/icons/$id" "$name" "$base"
  )
}
variant palette.env       AlanOS      "Alan-OS"       BreezeDark
variant palette-light.env AlanOSLight "Alan-OS Light" BreezeLight
echo "Built into $(pwd)/build"
