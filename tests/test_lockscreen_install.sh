#!/bin/bash
# Tests for setup/lockscreen.sh. Run: bash tests/test_lockscreen_install.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0
check() { if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export XDG_DATA_HOME=$T/data XDG_CONFIG_HOME=$T/config XDG_STATE_HOME=$T/state
PKG=$XDG_DATA_HOME/plasma/shells/org.alanos.lockscreen
DROPIN=$XDG_CONFIG_HOME/systemd/user/plasma-kwin_wayland.service.d/alanos-lockscreen.conf
BUILD=$T/build; mkdir -p "$BUILD/lockscreen/AlanOS"; echo "// ours" > "$BUILD/lockscreen/AlanOS/LockScreenUi.qml"

ok=0; msg=""
ALANOS_BUILD=$BUILD "$ROOT/setup/lockscreen.sh" install AlanOS > /dev/null 2>&1 || { ok=1; msg="rc"; }
grep -q "ours" "$PKG/contents/lockscreen/LockScreenUi.qml" 2>/dev/null || { ok=1; msg+=" qml"; }
python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['X-Plasma-APIVersion']=='2' and d['KPackageStructure']=='Plasma/Shell' and d['KPlugin']['Id']=='org.alanos.lockscreen'" "$PKG/metadata.json" 2>/dev/null || { ok=1; msg+=" metadata"; }
grep -qx "Environment=PLASMA_DEFAULT_SHELL=org.alanos.lockscreen" "$DROPIN" 2>/dev/null || { ok=1; msg+=" dropin"; }
check test_install_package_and_dropin $ok "$msg"

ok=0; msg=""
rm -rf "$BUILD/lockscreen/AlanOS"
ALANOS_BUILD=$BUILD "$ROOT/setup/lockscreen.sh" install AlanOS > "$T/out" 2>&1 || { ok=1; msg="rc"; }
[[ -e $PKG || -e $DROPIN ]] && { ok=1; msg+=" stock not restored"; }
grep -qi "stock" "$T/out" || { ok=1; msg+=" no message"; }
check test_missing_build_keeps_stock $ok "$msg"

ok=0; msg=""
mkdir -p "$BUILD/lockscreen/AlanOS"; echo x > "$BUILD/lockscreen/AlanOS/LockScreenUi.qml"
ALANOS_BUILD=$BUILD "$ROOT/setup/lockscreen.sh" install AlanOS > /dev/null 2>&1
"$ROOT/setup/lockscreen.sh" remove > /dev/null 2>&1 || { ok=1; msg="rc"; }
[[ -e $PKG || -e $DROPIN ]] && { ok=1; msg+=" left files"; }
check test_remove $ok "$msg"

echo "$PASS passed, $FAIL failed"; [[ $FAIL == 0 ]]
