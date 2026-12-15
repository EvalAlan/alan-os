#!/usr/bin/env python3
"""Alan-OS terminal colours for Ghostty, Konsole, kitty and Alacritty.

usage: terminals.py OUT_DIR "Display Name" FILE_ID   (background/accent come from the palette env vars)
The background is the window colour, so the terminal runs straight into the title bar.
"""
import os, sys

out, name, fid = sys.argv[1:4]
E = os.environ
DARK = E.get("VARIANT", "dark") == "dark"
BG = E["WINDOW_COLOR"]
ACCENT = E["ACCENT_COLOR"]
if DARK:
    FG, SEL = "#e2e8f0", "#2f3f55"
    #        black      red        green      yellow     blue       magenta    cyan    white
    NORMAL = ["#1b2330", "#f87171", "#34d399", "#fbbf24", "#60a5fa", "#c084fc", ACCENT, "#cbd5e1"]
    BRIGHT = ["#4b5a70", "#fca5a5", "#6ee7b7", "#fcd34d", "#93c5fd", "#d8b4fe", "#5eead4", "#f1f5f9"]
else:
    FG, SEL = "#1e293b", "#b8c7da"
    NORMAL = ["#1e293b", "#dc2626", "#047857", "#b45309", "#2563eb", "#9333ea", ACCENT, "#94a3b8"]
    BRIGHT = ["#64748b", "#ef4444", "#059669", "#d97706", "#3b82f6", "#a855f7", "#14b8a6", "#f8fafc"]
COLORS = NORMAL + BRIGHT

def rgb(h):
    h = h.lstrip("#"); return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))

def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write(text)

# Ghostty: themes/<name>, used as `theme = light:Alan-OS Light,dark:Alan-OS`
w(f"{out}/ghostty/{name}", "".join(f"palette = {i}={c}\n" for i, c in enumerate(COLORS)) +
  f"background = {BG}\nforeground = {FG}\ncursor-color = {ACCENT}\ncursor-text = {BG}\n"
  f"selection-background = {SEL}\nselection-foreground = {FG}\n")

# Konsole: ~/.local/share/konsole/<id>.colorscheme
ks = [("Background", BG), ("BackgroundIntense", BG), ("BackgroundFaint", BG),
      ("Foreground", FG), ("ForegroundIntense", FG), ("ForegroundFaint", FG)]
for i in range(8):
    ks += [(f"Color{i}", NORMAL[i]), (f"Color{i}Intense", BRIGHT[i]), (f"Color{i}Faint", NORMAL[i])]
w(f"{out}/konsole/{fid}.colorscheme",
  "".join(f"[{k}]\nColor={rgb(v)}\n\n" for k, v in ks) +
  f"[General]\nDescription={name}\nOpacity=1\nWallpaper=\n")

# kitty: include it from kitty.conf
w(f"{out}/kitty/{fid}.conf", f"# {name}\nbackground {BG}\nforeground {FG}\ncursor {ACCENT}\n"
  f"cursor_text_color {BG}\nselection_background {SEL}\nselection_foreground {FG}\n"
  f"active_border_color {ACCENT}\n" + "".join(f"color{i} {c}\n" for i, c in enumerate(COLORS)))

# Alacritty: general.import it from alacritty.toml
names = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]
w(f"{out}/alacritty/{fid}.toml",
  f"# {name}\n[colors.primary]\nbackground = \"{BG}\"\nforeground = \"{FG}\"\n\n"
  f"[colors.cursor]\ncursor = \"{ACCENT}\"\ntext = \"{BG}\"\n\n"
  f"[colors.selection]\nbackground = \"{SEL}\"\ntext = \"{FG}\"\n\n"
  "[colors.normal]\n" + "".join(f"{n} = \"{c}\"\n" for n, c in zip(names, NORMAL)) +
  "\n[colors.bright]\n" + "".join(f"{n} = \"{c}\"\n" for n, c in zip(names, BRIGHT)))
