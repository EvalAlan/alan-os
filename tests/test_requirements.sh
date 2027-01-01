#!/bin/bash
# Tests for setup/requirements.sh; nothing is really installed. Run: bash tests/test_requirements.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/setup/lib.sh"; source "$ROOT/setup/requirements.sh"
PASS=0; FAIL=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
is() { if [[ $2 == "$3" ]]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); printf 'FAIL %s: got [%s] want [%s]\n' "$1" "$2" "$3"; fi; }
has() { if [[ $2 == *"$3"* ]]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); printf 'FAIL %s: [%s] lacks [%s]\n' "$1" "$2" "$3"; fi; }

is "every line has six fields" "$(requirements | awk -F'|' 'NF != 6 || $4 == "" || $5 == "" || $6 == ""')" ""
is "the real checks run" "$(missing need >/dev/null; echo $?)" 0
is "a plugin that isn't there" "$(have plugin nope*; echo $?)" 1
have plugin '*' && is "plugin patterns match" "$(have plugin 'platforms*'; echo $?)" 0

# stand-ins: GONE lists what's missing; the fake pacman and paru "install" it
have() { ! grep -qxF "$1 $2" "$T/gone"; }
gone() { printf '%s\n' "$@" > "$T/gone"; : > "$T/log"; }
pacman() { :; }
sudo() { echo "$*" >> "$T/log"; ((${BROKEN:-0})) && return 1; : > "$T/gone"; }
paru() { echo "paru $*" >> "$T/log"; ((${BROKEN:-0})) || : > "$T/gone"; }
interactive() { true; }
ask() { echo "asked" >> "$T/log"; [[ $ANSWER == y ]]; }
run() { out=$("$@" 2>&1); rc=$?; }

ANSWER=y; gone; run check_requirements offer
is "nothing missing: quiet" "$rc:$out:$(cat "$T/log")" "0::"
gone "gi " "cmd kreadconfig6" "cmd kwriteconfig6"; run check_requirements offer
is "installs each package once" "$(tail -1 "$T/log")" "pacman -S --needed kconfig python-gobject"
is "then carries on" "$rc" 0
has "names the feature" "$out" "Focus and Game mode"
ANSWER=n; gone "gi "; run check_requirements offer
is "declined feature: carries on" "$rc:$(cat "$T/log")" "0:asked"
gone "cmd gzip"; run check_requirements offer
is "declined need: stops" "$rc" 1
ANSWER=y BROKEN=1; gone "cmd gzip"; run check_requirements offer
is "failed install: stops" "$rc" 1
has "and says so" "$out" "Still missing"
BROKEN=0; gone "cmd gzip" "icons WhiteSur-dark" "cmd crystal-dock"; run check_requirements
is "--check never asks" "$rc:$(cat "$T/log")" "1:"
has "--check lists looks" "$out" "WhiteSur icons"
has "--check mentions the dock" "$out" "--dock"
interactive() { false; }; gone "gi "; run check_requirements offer
is "no terminal: no question" "$rc:$(cat "$T/log")" "0:"

gone; run install_crystal_dock
is "dock already there" "$rc:$(cat "$T/log")" "0:"
gone "cmd crystal-dock"; run install_crystal_dock
is "dock from the AUR" "$rc:$(cat "$T/log")" "0:paru -S --needed crystal-dock-git"
BROKEN=1; gone "cmd crystal-dock"; run install_crystal_dock
is "dock not installed" "$rc" 1
on_arch() { false; }; gone "cmd crystal-dock"; run install_crystal_dock
is "other distributions: told, nothing run" "$rc:$(cat "$T/log")" "1:"
interactive() { true; }; gone "gi "; run check_requirements offer
is "other distributions: no question" "$rc:$(cat "$T/log")" "0:"
is "and no Arch package names" "$(grep -c python-gobject <<<"$out")" 0

echo "$PASS passed, $FAIL failed"; [[ $FAIL == 0 ]]
