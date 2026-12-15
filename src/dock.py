# Alan-OS: adds the dock (south-*) and menu bar (north-*) backgrounds to a copy of
# Breeze's widgets/panel-background.svgz. Usage: dock.py IN.svg OUT.svg OPACITY
# Colours and sizes come from palette.env via the environment (see build.sh).
import os, re, sys
src, out = sys.argv[1], sys.argv[2]
E = os.environ.get
R = float(E('DOCK_RADIUS', '24'))                       # dock corner radius
FILL, FOP = E('BAR_COLOR', '#283444'), 0.80             # bar colour
LINE, LOP = E('EDGE_COLOR', '#0f172a'), 0.70            # outer edge
HI, HOP = '#ffffff', float(E('HIGHLIGHT_OPACITY', '0.10'))  # inner highlight
M = int(E('DOCK_SIDE_MARGIN', '16'))                    # dock side padding
s = open(src).read()
import re as _re
m=_re.search(r'<svg\b[^>]*>', s); root=m.group(0)
root2=_re.sub(r'\swidth="[^"]*"',' width="400"',root,count=1)
root2=_re.sub(r'\sheight="[^"]*"',' height="140"',root2,count=1)
root2=_re.sub(r'viewBox="[^"]*"','viewBox="0 0 400 140"',root2,count=1)
s=s[:m.start()]+root2+s[m.end():]
FOP=float(sys.argv[3]) if len(sys.argv)>3 else FOP
names = ['topleft','top','topright','left','center','right','bottomleft','bottom','bottomright']
for n in names:
    for p in ('south-', 'south-mask-'):
        s = s.replace(f'id="{p}{n}"', f'id="old-{p}{n}"')
X0, Y0, W = 200.0, 2.0, 10.0
def corner(id_, x, y, sx, sy, mask=False):
    # tile RxR; rounded corner at (sx,sy) side: sx=-1 left, 1 right; sy=-1 top, 1 bottom
    # build for top-left then mirror via transform
    t = f'translate({x + (R if sx>0 else 0)},{y + (R if sy>0 else 0)}) scale({-1 if sx>0 else 1},{-1 if sy>0 else 1})'
    g = f'<g id="{id_}" transform="{t}"><rect x="0" y="0" width="{R}" height="{R}" style="fill:none"/>'
    if mask:
        g += f'<path d="M {R},0 A {R},{R} 0 0 0 0,{R} L {R},{R} Z" style="fill:#000000"/>'
    else:
        g += f'<path d="M {R},0 A {R},{R} 0 0 0 0,{R} L {R},{R} Z" style="fill:{FILL};opacity:{FOP}"/>'
        def ring(a, b, col, op):
            # filled band between radius a (outer) and b (inner), tile-local coords centre (R,R)
            return (f'<path d="M {R},{R-a} A {a},{a} 0 0 0 {R-a},{R} L {R-b},{R} A {b},{b} 0 0 1 {R},{R-b} Z" '
                    f'style="fill:{col};opacity:{op}"/>')
        g += ring(R, R-1, LINE, LOP) + ring(R-1, R-2, HI, HOP)
    return g + '</g>'
def edge(id_, x, y, w, h, side, mask=False):
    g = f'<g id="{id_}"><rect x="{x}" y="{y}" width="{w}" height="{h}" style="fill:{"#000000" if mask else FILL};opacity:{1 if mask else FOP}"/>'
    if not mask and side:
        if side=='top':    a=(x,y,w,1); b=(x,y+1,w,1)
        if side=='bottom': a=(x,y+h-1,w,1); b=(x,y+h-2,w,1)
        if side=='left':   a=(x,y,1,h); b=(x+1,y,1,h)
        if side=='right':  a=(x+w-1,y,1,h); b=(x+w-2,y,1,h)
        g += f'<rect x="{a[0]}" y="{a[1]}" width="{a[2]}" height="{a[3]}" style="fill:{LINE};opacity:{LOP}"/>'
        g += f'<rect x="{b[0]}" y="{b[1]}" width="{b[2]}" height="{b[3]}" style="fill:{HI};opacity:{HOP}"/>'
    return g + '</g>'
def frame(prefix, x0, mask):
    y0=Y0; cx=x0+R; cy=y0+R; rx=cx+W; by=cy+W
    return ''.join([
        corner(prefix+'topleft', x0, y0, -1, -1, mask),
        edge(prefix+'top', cx, y0, W, R, 'top', mask),
        corner(prefix+'topright', rx, y0, 1, -1, mask),
        edge(prefix+'left', x0, cy, R, W, 'left', mask),
        edge(prefix+'center', cx, cy, W, W, None, mask),
        edge(prefix+'right', rx, cy, R, W, 'right', mask),
        corner(prefix+'bottomleft', x0, by, -1, 1, mask),
        edge(prefix+'bottom', cx, by, W, R, 'bottom', mask),
        corner(prefix+'bottomright', rx, by, 1, 1, mask),
    ])
hints = (f'<rect id="south-hint-top-margin" x="200" y="80" width="4" height="4" style="fill:#ff00ff"/>'
         f'<rect id="south-hint-bottom-margin" x="206" y="80" width="4" height="4" style="fill:#ff00ff"/>'
         f'<rect id="south-hint-left-margin" x="212" y="80" width="{M}" height="4" style="fill:#ff00ff"/>'
         f'<rect id="south-hint-right-margin" x="212" y="86" width="{M}" height="4" style="fill:#ff00ff"/>')
new = '<g id="slate-dock">' + frame('south-', X0, False) + frame('south-mask-', X0+2*R+W+10, True) + hints + '</g>'

# ---- top menu bars (north-*): square, same colour, dark line along the bottom ----
for n in names:
    for p_ in ('north-', 'north-mask-'):
        s = s.replace(f'id="{p_}{n}"', f'id="old-{p_}{n}"')
def nframe(prefix, x0, y0, mask):
    T, W2 = 4.0, 10.0
    # Top bars are more see-through than the dock, so the blurred wallpaper tints each screen's bar.
    top_op = min(FOP, float(E('TOP_BAR_OPACITY', str(FOP))))
    col = "#000000" if mask else FILL; op = 1 if mask else top_op
    def r(id_, x, y, w, h, line=False):
        g = f'<g id="{id_}"><rect x="{x}" y="{y}" width="{w}" height="{h}" style="fill:{col};opacity:{op}"/>'
        if line and not mask:
            g += f'<rect x="{x}" y="{y+h-1}" width="{w}" height="1" style="fill:{LINE};opacity:{LOP}"/>'
        return g + '</g>'
    cx, rx, cy, by = x0+T, x0+T+W2, y0+T, y0+T+W2
    return ''.join([r(prefix+'topleft',x0,y0,T,T), r(prefix+'top',cx,y0,W2,T), r(prefix+'topright',rx,y0,T,T),
        r(prefix+'left',x0,cy,T,W2), r(prefix+'center',cx,cy,W2,W2), r(prefix+'right',rx,cy,T,W2),
        r(prefix+'bottomleft',x0,by,T,T,True), r(prefix+'bottom',cx,by,W2,T,True), r(prefix+'bottomright',rx,by,T,T,True)])
nhints = ''.join(f'<rect id="north-hint-{k}-margin" x="{300+i*6}" y="110" width="4" height="4" style="fill:#ff00ff"/>' for i,k in enumerate(['top','bottom','left','right']))
new += '<g id="slate-topbar">' + nframe('north-', 300, 80, False) + nframe('north-mask-', 330, 80, True) + nhints + '</g>'
i = s.rfind('</svg>')
s = s[:i] + new + '\n' + s[i:]
open(out,'w').write(s)
