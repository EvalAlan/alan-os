#!/usr/bin/env python3
"""Alan-OS window decoration (Aurorae theme): title bar in the window colour, soft shadow,
macOS-style traffic-light buttons on the left.

usage: aurorae.py OUT_DIR THEME_ID "Display Name"   (colours come from the palette env vars)
"""
import base64, os, shutil, subprocess, sys, tempfile

out, theme_id, name = sys.argv[1:4]
env = os.environ
MAGICK = shutil.which("magick") or shutil.which("convert")
if not MAGICK:
    sys.exit("Building the Alan-OS window decoration requires ImageMagick (magick or convert).")
DARK = env.get("VARIANT", "dark") == "dark"
TITLE = env["WINDOW_COLOR"]
TEXT, TEXT_INACTIVE = ("#e2e8f0", "#64748b") if DARK else ("#1e293b", "#64748b")

# Geometry (logical px). Title area = TitleEdgeTop + TitleHeight + TitleEdgeBottom.
PAD_L = PAD_R = 32; PAD_T = 24; PAD_B = 40      # shadow room around the window
EDGE_T, TITLE_H, EDGE_B = 7, 18, 7
T = EDGE_T + TITLE_H + EDGE_B
R = 10                                           # window corner radius
E = 44                                           # corner tiles reach this far in, past the shadow's curve
CL = CR = PAD_L + E; RT = PAD_T + T + E; RB = PAD_B + E; C = 20
W, H = CL + C + CR, RT + C + RB
WX0, WY0, WX1, WY1 = PAD_L, PAD_T, W - PAD_R, H - PAD_B   # window rectangle inside the canvas
SCALE = 2                                        # shadow bitmaps are drawn at 2x for HiDPI screens

def shadow_png(alpha, sigma, dy):
    """Whole-canvas shadow at 2x with the window shape cut out (so translucent windows stay clean)."""
    s = SCALE
    with tempfile.TemporaryDirectory() as d:
        p = f"{d}/s.png"
        subprocess.run([MAGICK, "-size", f"{W*s}x{H*s}", "xc:none",
            "-fill", f"rgba(0,0,0,{alpha})",
            "-draw", f"roundrectangle {WX0*s},{(WY0+dy)*s} {WX1*s-1},{(WY1+dy)*s-1} {R*s},{R*s}",
            "-channel", "A", "-blur", f"0x{sigma*s}", "+channel",
            "(", "-size", f"{W*s}x{H*s}", "xc:none", "-fill", "white",
            "-draw", f"roundrectangle {WX0*s},{WY0*s} {WX1*s-1},{WY1*s-1} {R*s},{R*s}", ")",
            "-compose", "DstOut", "-composite", p], check=True)
        return p, open(p, "rb").read()

def crop(png_bytes, x, y, w, h):
    s = SCALE
    r = subprocess.run([MAGICK, "png:-", "-crop", f"{w*s}x{h*s}+{x*s}+{y*s}", "+repage", "png:-"],
                       input=png_bytes, capture_output=True, check=True)
    return base64.b64encode(r.stdout).decode()

TILES = {  # name: (x, y, w, h)
    "topleft": (0, 0, CL, RT), "top": (CL, 0, C, RT), "topright": (CL + C, 0, CR, RT),
    "left": (0, RT, CL, C), "center": (CL, RT, C, C), "right": (CL + C, RT, CR, C),
    "bottomleft": (0, RT + C, CL, RB), "bottom": (CL, RT + C, C, RB), "bottomright": (CL + C, RT + C, CR, RB),
}

def title_shape(name, x, y, w, h):
    """The part of the title bar that falls in this tile (rounded top corners)."""
    ty0, ty1 = WY0, WY0 + T
    if name == "topleft":
        return (f'<path d="M{WX0},{ty1} V{ty0+R} A{R},{R} 0 0 1 {WX0+R},{ty0} H{x+w} V{ty1} Z" '
                f'fill="{TITLE}"/>')
    if name == "top":
        return f'<rect x="{x}" y="{ty0}" width="{w}" height="{T}" fill="{TITLE}"/>'
    if name == "topright":
        return (f'<path d="M{x},{ty0} H{WX1-R} A{R},{R} 0 0 1 {WX1},{ty0+R} V{ty1} H{x} Z" '
                f'fill="{TITLE}"/>')
    return ""

def frame(prefix, alpha, sigma, dy):
    _, png = shadow_png(alpha, sigma, dy)
    parts = []
    for n, (x, y, w, h) in TILES.items():
        parts.append(f'<g id="{prefix}-{n}">'
                     f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#000" fill-opacity="0"/>'
                     f'<image x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="none" '
                     f'xlink:href="data:image/png;base64,{crop(png, x, y, w, h)}"/>'
                     f'{title_shape(n, x, y, w, h)}</g>')
    return "\n".join(parts)

shadow = (0.55, 9, 6) if DARK else (0.30, 9, 6)
shadow_in = (0.35, 7, 4) if DARK else (0.18, 7, 4)
max_y = H + 10
decoration = f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
     width="{W}" height="{max_y + T}" viewBox="0 0 {W} {max_y + T}">
{frame("decoration", *shadow)}
{frame("decoration-inactive", *shadow_in)}
<rect id="decoration-maximized-center" x="0" y="{max_y}" width="{C}" height="{T}" fill="{TITLE}"/>
<rect id="decoration-maximized-inactive-center" x="{C + 4}" y="{max_y}" width="{C}" height="{T}" fill="{TITLE}"/>
</svg>
'''

# --- Buttons: 16x16 box, 13 px circle -------------------------------------------------
COLORS = {"close": ("#ff5f57", "#e0443e"), "minimize": ("#febc2e", "#dea123"),
          "maximize": ("#28c840", "#1aab29"), "restore": ("#28c840", "#1aab29")}
GREY = ("#3b4656", "#334052") if DARK else ("#c3ccd8", "#b2bdcb")
def glyph(kind, colour, ox):
    """Hover symbols, drawn without transforms (KSvg ignores parent transforms for element bounds)."""
    st = f'stroke="{colour}" stroke-width="1.3" stroke-linecap="round" fill="none" opacity="0.75"'
    if kind == "close":
        return f'<path d="M{ox+5.4},5.4 l5.2,5.2 m0,-5.2 l-5.2,5.2" {st}/>'
    if kind == "minimize":
        return f'<path d="M{ox+4.8},8 h6.4" {st}/>'
    if kind == "maximize":   # two triangles pointing out (full screen)
        return f'<path d="M{ox+5},9.6 v-4.6 h4.6 z m6,-3.2 v4.6 h-4.6 z" fill="{colour}" opacity="0.75"/>'
    return f'<path d="M{ox+8.4},4.4 v3.2 h3.2 z m-0.8,7.2 v-3.2 h-3.2 z" fill="{colour}" opacity="0.75"/>'

def button(kind):
    fill, ring = COLORS[kind]
    gc = {"close": "#4d0000", "minimize": "#5c3c00", "maximize": "#0a4a12", "restore": "#0a4a12"}[kind]
    states = [("active", fill, ring, False, False), ("hover", fill, ring, True, False),
              ("pressed", fill, ring, True, True), ("inactive", *GREY, False, False),
              ("hover-inactive", fill, ring, True, False), ("pressed-inactive", fill, ring, True, True),
              ("deactivated", *GREY, False, False), ("deactivated-inactive", *GREY, False, False)]
    cells = []
    for i, (prefix, f, r, show, dark) in enumerate(states):
        ox = i * 20
        shade = f'<circle cx="{ox+8}" cy="8" r="6.5" fill="#000" fill-opacity="0.18"/>' if dark else ""
        cells.append(f'<g id="{prefix}-center"><rect x="{ox}" y="0" width="16" height="16" fill="#000" fill-opacity="0"/>'
                     f'<circle cx="{ox+8}" cy="8" r="6.5" fill="{f}" stroke="{r}" stroke-width="0.6"/>{shade}'
                     f'{glyph(kind, gc, ox) if show else ""}</g>')
    w = len(states) * 20
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="16" viewBox="0 0 {w} 16">\n' + "\n".join(cells) + "\n</svg>\n"

def rgb(h): h = h.lstrip("#"); return ",".join(str(int(h[i:i+2], 16)) for i in (0, 2, 4))

os.makedirs(out, exist_ok=True)
open(f"{out}/decoration.svg", "w").write(decoration)
for k in COLORS:
    open(f"{out}/{k}.svg", "w").write(button(k))
open(f"{out}/{theme_id}rc", "w").write(f"""[General]
ActiveTextColor={rgb(TEXT)}
InactiveTextColor={rgb(TEXT_INACTIVE)}
TitleAlignment=Center
TitleVerticalAlignment=Center
UseTextShadow=false
Shadow=true
Animation=120
LeftButtons=XIA
RightButtons=

[Layout]
BorderTop=0
BorderLeft=0
BorderRight=0
BorderBottom=0
BorderLeftMaximized=0
BorderRightMaximized=0
BorderBottomMaximized=0
TitleEdgeTop={EDGE_T}
TitleEdgeBottom={EDGE_B}
TitleEdgeLeft=12
TitleEdgeRight=12
TitleEdgeTopMaximized={EDGE_T}
TitleEdgeBottomMaximized={EDGE_B}
TitleEdgeLeftMaximized=12
TitleEdgeRightMaximized=12
TitleBorderLeft=12
TitleBorderRight=12
TitleHeight={TITLE_H}
ButtonWidth=16
ButtonHeight=16
ButtonSpacing=6
ButtonMarginTop=1
ExplicitButtonSpacer=8
PaddingTop={PAD_T}
PaddingBottom={PAD_B}
PaddingLeft={PAD_L}
PaddingRight={PAD_R}
""")
open(f"{out}/metadata.desktop", "w").write(f"""[Desktop Entry]
Name={name}
Comment=Alan-OS window decoration with macOS-style buttons
X-KDE-PluginInfo-Author=Alan-OS contributors
X-KDE-PluginInfo-Name={theme_id}
X-KDE-PluginInfo-Version=1.0
X-KDE-PluginInfo-License=GPL-3.0-or-later
X-KDE-PluginInfo-EnabledByDefault=true
""")
