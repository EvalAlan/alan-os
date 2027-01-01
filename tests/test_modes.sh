#!/bin/bash
# setup/modes.sh, the wallpaper accent and Quick Look's file handling, in a throwaway home with stubs.
# Run: bash tests/test_modes.sh
set -u
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
check() { if [[ $2 == "$3" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $1: got '$2', wanted '$3'"; fi; }
export HOME=$T XDG_CONFIG_HOME=$T/config XDG_DATA_HOME=$T/data XDG_STATE_HOME=$T/state XDG_RUNTIME_DIR=$T/run
mkdir -p "$T"/{bin,config,data,state,run}
for c in systemctl busctl systemd-run notify-send; do printf '#!/bin/bash\necho "%s $*" >> "$HOME/log"\n' $c > "$T/bin/$c"; done
cat > "$T/bin/plasma-apply-colorscheme" <<'S'
#!/bin/bash
echo "colors $*" >> "$HOME/log"
[[ $1 == --* ]] || kwriteconfig6 --file kdeglobals --group General --key ColorScheme "$1"
S
cat > "$T/bin/qml6" <<'S'
#!/bin/bash
while [[ $1 != -- ]]; do shift; done; shift
printf '%s\n' "$@" > "$HOME/look"; [[ -n $5 ]] && cat "$5" > "$HOME/looktext"
S
printf '#!/bin/bash\ncat "$HOME/wallpaper"\n' > "$T/bin/qdbus-stub"
chmod +x "$T/bin/"*; export PATH=$T/bin:$PATH ALANOS_QDBUS=$T/bin/qdbus-stub
night() { kreadconfig6 --file kwinrc --group NightColor --key "$1"; }

bash setup/modes.sh install || { echo "FAIL install"; fail=$((fail+1)); }
B=$XDG_DATA_HOME/alanos/bin
check "warm by default" "$(night NightTemperature) $(night Active)" "3400 true"
check "no placeholders left" "$(grep -rl '@BIN@\|@CONFIG@' "$T/config" "$XDG_DATA_HOME/kio" "$XDG_DATA_HOME/dbus-1")" ""
check "service menu may run" "$([[ -x $XDG_DATA_HOME/kio/servicemenus/alanos-quicklook.desktop ]] && echo yes)" yes
kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature 5000
bash setup/modes.sh install
check "own warmth kept" "$(night NightTemperature)" 5000

# accent
im=magick; command -v magick >/dev/null || im=convert
$im -size 40x40 xc:'#b05010' "$T/a b%#é.png"; $im -size 40x40 xc:'#808080' "$T/grey.png"; $im -size 40x40 xc:'#1040c0' "$T/blue.png"
kwriteconfig6 --file kdeglobals --group General --key ColorScheme AlanOS
echo "file://$T/a%20b%25%23%C3%A9.png" > "$T/wallpaper"
: > "$T/log"; "$B/alanos-accent" update; check "does nothing while off" "$(cat "$T/log")" ""
"$B/alanos-accent" on
c=$(sed -n 's/^colors --accent-color #//p' "$T/log"); r=$((16#${c:0:2})); b=$((16#${c:4:2}))
check "orange picture, orange accent ($c)" "$((r > b + 60))" 1
check status "$("$B/alanos-accent" status)" on
: > "$T/log"; "$B/alanos-accent" update; check "same picture, nothing to do" "$(cat "$T/log")" ""
echo "file://$T/blue.png" > "$T/wallpaper"; "$B/alanos-accent" update
c=$(sed -n 's/^colors --accent-color #//p' "$T/log"); check "blue picture ($c)" "$((16#${c:4:2} > 16#${c:0:2} + 60))" 1
: > "$T/log"; echo "file://$T/grey.png" > "$T/wallpaper"; "$B/alanos-accent" update
check "grey picture: the plain accent" "$(grep ^colors "$T/log")" "colors AlanOS"
: > "$T/log"; "$B/alanos-accent" off
check "off: the plain accent" "$(grep ^colors "$T/log")" "colors AlanOS"
check "scheme still set" "$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)" AlanOS
mkdir -p "$T/xdg"; printf '[General]\nColorScheme=AlanOS\n' > "$T/xdg/kdeglobals"; export XDG_CONFIG_DIRS=$T/xdg
sed -i '/^ColorScheme=/d' "$T/config/kdeglobals"; echo "file://$T/blue.png" > "$T/wallpaper"
"$B/alanos-accent" on; "$B/alanos-accent" off
check "a default scheme stays a default" "$(grep -c '^ColorScheme=' "$T/config/kdeglobals")" 0

# Quick Look
f="$T/it's a \"50%\" #1 naïve file.txt"; printf 'hello\n' > "$f"
"$B/alanos-quicklook" "$f"
check "text kind" "$(sed -n 1p "$T/look")" text
check "odd name kept" "$(sed -n 2p "$T/look")" "$f"
check "text passed" "$(cat "$T/looktext")" hello
check "copy removed" "$(ls "$XDG_RUNTIME_DIR")" ""
"$B/alanos-quicklook" "$T/blue.png"; check "image kind" "$(sed -n 1p "$T/look")" image
"$B/alanos-quicklook" "$T/bin"; check "folder" "$(sed -n '1p;4p' "$T/look" | xargs)" "other -1"
"$B/alanos-quicklook" "$T/gone" 2>/dev/null; check "missing file" $? 1

bash setup/modes.sh undo || { echo "FAIL undo"; fail=$((fail+1)); }
check "undo leaves no files" "$(find "$T/config/systemd" "$XDG_DATA_HOME" -type f ! -name qt-dbus ! -name dolphinui.rc)" ""
echo "$pass passed, $fail failed"; ((fail == 0))
