#!/bin/bash
# Runs the QML checks for the system display widget offscreen, a few at a time.
# Run: bash tests/test_sysdisplay_qml.sh
set -u
cd "$(dirname "$0")/.."
export QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1
# tests that click need Qt's test runner, which most distributions keep off the PATH
for r in qmltestrunner6 qmltestrunner-qt6 /usr/lib/qt6/bin/qmltestrunner /usr/lib64/qt6/bin/qmltestrunner; do
  command -v "$r" >/dev/null && { export RUNNER=$r; break; }
done
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
printf '%s\n' tests/qml/tst_*.qml | OUT=$out xargs -P 5 -I{} bash -c '
  run=(qml6 "$1"); grep -q "^import QtTest" "$1" && run=("${RUNNER:-qmltestrunner}" -input "$1")
  timeout 20 "${run[@]}" >"$OUT/$(basename "$1")" 2>&1' _ {}
fail=0; pass=0
for t in tests/qml/tst_*.qml; do
  o=$out/$(basename "$t")
  p=$(grep -c "PASS " "$o"); f=$(grep -c -E "FAIL[ !]|Error|error:" "$o")
  pass=$((pass + p)); fail=$((fail + f))
  ((f || !p)) && { echo "--- $t"; grep -E "FAIL[ !]|rror" "$o"; ((p)) || { echo "no checks ran"; fail=$((fail + 1)); }; }
done
echo "$pass passed, $fail failed"
((fail == 0))
