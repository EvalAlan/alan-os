#!/bin/bash
# Checks which app the logo menu's Software… opens.  Run: bash tests/test_software.sh
set -u
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
check() { if [[ $2 == "$3" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $1: got '$2', wanted '$3'"; fi; }
mkdir -p "$T/bin" "$T/config/alanos"
app() { printf '#!/bin/bash\necho "%s $*"\n' "$1" > "$T/bin/$1"; chmod +x "$T/bin/$1"; }
for c in bash sh sed tail; do ln -s "$(command -v $c)" "$T/bin/$c"; done
run() { env -i HOME="$T" XDG_CONFIG_HOME="$T/config" PATH="$T/bin" bash setup/alanos-software; }
app systemsettings; check "nothing else installed" "$(run)" "systemsettings "
app plasma-discover; check "Discover" "$(run)" "plasma-discover "
app cachyos-pi; check "CachyOS installer" "$(run)" "cachyos-pi "
app shelly-ui
printf '# software = nope\nbrowser = x\nsoftware = shelly-ui --page updates\n' > "$T/config/alanos/launchers.conf"
check "your choice, with options" "$(run)" "shelly-ui --page updates"
echo 'software = not-installed' > "$T/config/alanos/launchers.conf"
check "falls back when your choice is missing" "$(run)" "cachyos-pi "
echo "$pass passed, $fail failed"; ((fail == 0))
