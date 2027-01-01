#!/bin/bash
# Crystal Dock colours from palette.env and palette-light.env, following light/dark.
# Run by setup/crystal-dock.sh, and by install.sh when Crystal Dock is in use.
#   setup/dock-colors.sh [undo]
set -euo pipefail
cd "$(dirname "$0")"
source lib.sh
units=$ALANOS_CONFIG/systemd/user
if [[ ${1:-} == undo ]]; then
  systemctl --user disable --now alanos-dock-colors.path 2>/dev/null || true
  rm -f "$units"/alanos-dock-colors.{path,service} "$ALANOS_DATA/alanos/bin/alanos-dock-colors"
  rm -rf "$ALANOS_DATA/alanos/dock"
  systemctl --user daemon-reload
  exit 0
fi
colors() (   # palette-file: the four colour keys, as #AARRGGBB
  source "$1"
  alpha=$(LC_ALL=C awk -v o="$BAR_OPACITY" 'BEGIN { printf "%02x", int(o * 255 + 0.5) }')
  printf 'backgroundColor2D=#%s%s\nborderColor=#b3%s\n' "$alpha" "${BAR_COLOR#\#}" "${EDGE_COLOR#\#}"
  printf 'activeIndicatorColor2D=#ff%s\ninactiveIndicatorColor2D=#ff%s\n' "${ACCENT_COLOR#\#}" "${DOT_COLOR#\#}"
)
mkdir -p "$ALANOS_DATA/alanos/dock" "$units"
colors ../palette.env > "$ALANOS_DATA/alanos/dock/dark.conf"
colors ../palette-light.env > "$ALANOS_DATA/alanos/dock/light.conf"
install -D -m 755 crystal-dock/alanos-dock-colors "$ALANOS_DATA/alanos/bin/alanos-dock-colors"
sed "s|^ExecStart=.*|ExecStart=\"$ALANOS_DATA/alanos/bin/alanos-dock-colors\"|" \
  crystal-dock/alanos-dock-colors.service > "$units/alanos-dock-colors.service"
sed "s|^PathChanged=.*|PathChanged=$ALANOS_CONFIG/kdeglobals|" \
  crystal-dock/alanos-dock-colors.path > "$units/alanos-dock-colors.path"
systemctl --user daemon-reload
systemctl --user enable -q --now alanos-dock-colors.path
"$ALANOS_DATA/alanos/bin/alanos-dock-colors"
