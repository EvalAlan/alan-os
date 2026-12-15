# Alan-OS: rounded slate glass for Plasma popups (calendar, tray popups, notifications, OSDs)
# and tooltips, matching the dock. Replaces the frame in a copy of Breeze's dialogs/background.svgz
# or widgets/tooltip.svgz; Breeze's shadows are kept.
# Usage: popups.py IN.svg OUT.svg OPACITY RADIUS MARGIN    (colours from palette.env via the environment)
import os, re, sys
src, out = sys.argv[1], sys.argv[2]
FOP, R, M = float(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5])
E = os.environ.get
FILL = E('BAR_COLOR', '#283444')
LINE, LOP = E('EDGE_COLOR', '#0f172a'), 0.55
HI, HOP = '#ffffff', float(E('HIGHLIGHT_OPACITY', '0.10'))
s = open(src).read()

# Make room: our frame goes below the existing artwork.
m = re.search(r'<svg\b[^>]*>', s); root = m.group(0)
w = float(re.search(r'\swidth="([\d.]+)', root).group(1)); h = float(re.search(r'\sheight="([\d.]+)', root).group(1))
X0, Y0 = 2.0, h + 10; W = 10.0
NW, NH = max(w, 2 * (2 * R + W) + 30), Y0 + 2 * R + W + 20
root2 = re.sub(r'\swidth="[^"]*"', f' width="{NW}"', root, count=1)
root2 = re.sub(r'\sheight="[^"]*"', f' height="{NH}"', root2, count=1)
root2 = re.sub(r'viewBox="[^"]*"', f'viewBox="0 0 {NW} {NH}"', root2, count=1)
s = s[:m.start()] + root2 + s[m.end():]

names = ['topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright']
for n in names:
    for p in ('', 'mask-'):
        s = s.replace(f'id="{p}{n}"', f'id="old-{p}{n}"')
for k in ('top', 'bottom', 'left', 'right'):
    s = s.replace(f'id="hint-{k}-margin"', f'id="old-hint-{k}-margin"')

def corner(id_, x, y, sx, sy, mask):
    t = f'translate({x + (R if sx > 0 else 0)},{y + (R if sy > 0 else 0)}) scale({-1 if sx > 0 else 1},{-1 if sy > 0 else 1})'
    g = f'<g id="{id_}" transform="{t}"><rect x="0" y="0" width="{R}" height="{R}" style="fill:none"/>'
    shape = f'M {R},0 A {R},{R} 0 0 0 0,{R} L {R},{R} Z'
    if mask:
        return g + f'<path d="{shape}" style="fill:#000000"/></g>'
    def ring(a, b, col, op):
        return (f'<path d="M {R},{R-a} A {a},{a} 0 0 0 {R-a},{R} L {R-b},{R} A {b},{b} 0 0 1 {R},{R-b} Z" '
                f'style="fill:{col};opacity:{op}"/>')
    return g + f'<path d="{shape}" style="fill:{FILL};opacity:{FOP}"/>' + ring(R, R - 1, LINE, LOP) + ring(R - 1, R - 2, HI, HOP) + '</g>'

def edge(id_, x, y, w, h, side, mask):
    g = f'<g id="{id_}"><rect x="{x}" y="{y}" width="{w}" height="{h}" style="fill:{"#000000" if mask else FILL};opacity:{1 if mask else FOP}"/>'
    if not mask and side:
        a, b = {'top': ((x, y, w, 1), (x, y + 1, w, 1)), 'bottom': ((x, y + h - 1, w, 1), (x, y + h - 2, w, 1)),
                'left': ((x, y, 1, h), (x + 1, y, 1, h)), 'right': ((x + w - 1, y, 1, h), (x + w - 2, y, 1, h))}[side]
        g += f'<rect x="{a[0]}" y="{a[1]}" width="{a[2]}" height="{a[3]}" style="fill:{LINE};opacity:{LOP}"/>'
        g += f'<rect x="{b[0]}" y="{b[1]}" width="{b[2]}" height="{b[3]}" style="fill:{HI};opacity:{HOP}"/>'
    return g + '</g>'

def frame(prefix, x0, mask):
    y0 = Y0; cx = x0 + R; cy = y0 + R; rx = cx + W; by = cy + W
    return ''.join([
        corner(prefix + 'topleft', x0, y0, -1, -1, mask), edge(prefix + 'top', cx, y0, W, R, 'top', mask),
        corner(prefix + 'topright', rx, y0, 1, -1, mask), edge(prefix + 'left', x0, cy, R, W, 'left', mask),
        edge(prefix + 'center', cx, cy, W, W, None, mask), edge(prefix + 'right', rx, cy, R, W, 'right', mask),
        corner(prefix + 'bottomleft', x0, by, -1, 1, mask), edge(prefix + 'bottom', cx, by, W, R, 'bottom', mask),
        corner(prefix + 'bottomright', rx, by, 1, 1, mask)])

hx = X0 + 2 * (2 * R + W) + 20
hints = ''.join(f'<rect id="hint-{k}-margin" x="{hx + i * 6}" y="{Y0}" width="{M}" height="{M}" style="fill:#ff00ff"/>'
                for i, k in enumerate(['top', 'bottom', 'left', 'right']))
new = '<g id="alanos-frame">' + frame('', X0, False) + frame('mask-', X0 + 2 * R + W + 10, True) + hints + '</g>'
s = s.replace('</svg>', new + '</svg>')
open(out, 'w').write(s)
