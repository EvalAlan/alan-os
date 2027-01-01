#!/bin/bash
# Checks that the dock's colours follow the palettes and the light/dark scheme.
# Run: bash tests/test_dock_colors.sh
set -u
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
check() { if [[ $2 == "$3" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $1: got '$2', wanted '$3'"; fi; }
export HOME=$T XDG_CONFIG_HOME=$T/config XDG_DATA_HOME=$T/data
conf=$XDG_CONFIG_HOME/crystal-dock/KDE/appearance.conf
mkdir -p "$T/bin" "${conf%/*}"
cat > "$T/bin/systemctl" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/systemctl.log"
S
cat > "$T/bin/kreadconfig6" <<'S'
#!/bin/bash
cat "$HOME/scheme"
S
chmod +x "$T/bin/"*; export PATH=$T/bin:$PATH
key() { sed -n "s/^$1=//p" "$conf"; }
restarts() { grep -c 'try-restart alanos-dock' "$T/systemctl.log" 2>/dev/null || true; }
run() { "$XDG_DATA_HOME/alanos/bin/alanos-dock-colors"; }

cp setup/crystal-dock/appearance.conf "$conf"
sed -i 's/^maximumIconSize=.*/maximumIconSize=99/' "$conf"
echo AlanOS > "$T/scheme"
bash setup/dock-colors.sh >/dev/null || { echo "FAIL setup/dock-colors.sh"; fail=$((fail+1)); }
check "dark background" "$(key backgroundColor2D)" "#bf283444"
check "dark matches the shipped file, no restart" "$(restarts)" 0

echo AlanOSLight > "$T/scheme"; run
check "light background" "$(key backgroundColor2D)" "#bfc9d5e4"
check "light border" "$(key borderColor)" "#b38fa1b8"
check "light active dot" "$(key activeIndicatorColor2D)" "#ff0f9e8c"
check "light running dot" "$(key inactiveIndicatorColor2D)" "#ff475569"
check "own zoom size kept" "$(key maximumIconSize)" 99
check "restarted once" "$(restarts)" 1
run; check "no restart when nothing changed" "$(restarts)" 1

echo BreezeDark > "$T/scheme"; run
check "other schemes left alone" "$(key backgroundColor2D)" "#bfc9d5e4"
echo AlanOS > "$T/scheme"; run
check "back to dark" "$(key backgroundColor2D)" "#bf283444"
echo "$pass passed, $fail failed"; ((fail == 0))
