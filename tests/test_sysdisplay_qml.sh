#!/bin/bash
# Runs the QML checks for the system display widget offscreen. Run: bash tests/test_sysdisplay_qml.sh
set -u
cd "$(dirname "$0")/.."
export QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1
fail=0; pass=0
for t in tests/qml/tst_*.qml; do
  out=$(timeout 20 qml6 "$t" 2>&1)
  p=$(grep -c "PASS " <<< "$out"); f=$(grep -c -E "FAIL |Error|error:" <<< "$out")
  pass=$((pass + p)); fail=$((fail + f))
  ((f || !p)) && { echo "--- $t"; grep -E "FAIL |rror" <<< "$out"; ((p)) || { echo "no checks ran"; fail=$((fail + 1)); }; }
done
echo "$pass passed, $fail failed"
((fail == 0))
