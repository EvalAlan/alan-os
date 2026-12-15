#!/usr/bin/env python3
"""Alan-OS icon theme: WhiteSur's rounded macOS-style icons, with the folders recoloured from
Apple blue to Alan-OS slate (symbols on folders use the teal accent).

usage: icons.py OUT_DIR THEME_NAME BASE_THEME   (e.g. build/icons/AlanOS "Alan-OS" WhiteSur-dark)
Does nothing (exit 0) if WhiteSur isn't installed; Alan-OS then keeps Breeze icons.
"""
import os, sys

out, name, base = sys.argv[1:4]
accent = os.environ.get("ACCENT_COLOR", "#1fc9b3")
SRC = None
for root in ("/usr/share/icons", os.path.expanduser("~/.local/share/icons")):
    if os.path.isdir(f"{root}/WhiteSur/places/scalable"):
        SRC = f"{root}/WhiteSur/places/scalable"
if not SRC:
    sys.exit(0)

# WhiteSur's folder blues -> slate, darkest to lightest; emblem teal -> Alan-OS accent
COLOURS = {"#46a2d7": "#4a6788", "#60c0f0": "#6786a8", "#83d4fb": "#8fa9c6", "#008ea2": accent}

dst = f"{out}/places/scalable"
os.makedirs(dst, exist_ok=True)
n = 0
for f in sorted(os.listdir(SRC)):
    if not f.endswith(".svg"):
        continue
    path = os.path.realpath(f"{SRC}/{f}")
    try:
        svg = open(path).read()
    except OSError:
        continue
    if "#46a2d7" not in svg.lower():
        continue
    for a, b in COLOURS.items():
        svg = svg.replace(a, b).replace(a.upper(), b)
    open(f"{dst}/{f}", "w").write(svg)
    n += 1

open(f"{out}/index.theme", "w").write(f"""[Icon Theme]
Name={name}
Comment=WhiteSur icons with Alan-OS slate folders
Inherits={base},WhiteSur,breeze{'-dark' if 'dark' in base else ''},hicolor
Directories=places/scalable

[places/scalable]
Size=64
Context=Places
MinSize=16
MaxSize=512
Type=Scalable
""")
print(f"{name}: {n} folder icons recoloured")
