# Alan-OS dock indicators: macOS-style dots under running apps (widgets/tasks.svgz).
# Usage: tasks.py IN.svg OUT.svg
import os, re, sys
src, out = sys.argv[1], sys.argv[2]
ACCENT = os.environ.get('ACCENT_COLOR', '#1fc9b3')
DOT = os.environ.get('DOT_COLOR', '#cbd5e1')
HOVER = os.environ.get('HOVER_COLOR', '#ffffff')
s = open(src).read()
m = re.search(r'<svg\b[^>]*>', s); root = m.group(0)
root2 = re.sub(r'viewBox="[^"]*"', 'viewBox="0 0 400 300"', root, count=1)
s = s[:m.start()] + root2 + s[m.end():]
parts = ['topleft','top','topright','left','center','right','bottomleft','bottom','bottomright']
states = {  # dot colour, dot opacity, hover background
    'normal':    (DOT, 0.85, None),
    'minimized': (DOT, 0.40, None),
    'focus':     (ACCENT,    1.00, None),
    'attention': ('#f59e0b', 1.00, None),
    'hover':     (None,      0,    (HOVER, 0.10)),
}
for st in states:
    for p in parts:
        s = s.replace(f'id="{st}-{p}"', f'id="old-{st}-{p}"')
C, E, BH, BW = 4.0, 10.0, 8.0, 100.0   # corner, edge, bottom height, bottom width
def frame(st, x, y, dot, dop, bg):
    f = (lambda: f'style="fill:{bg[0]};opacity:{bg[1]}"') if bg else (lambda: 'style="fill:none"')
    def g(id_, inner): return f'<g id="{st}-{id_}">{inner}</g>'
    def r(x_, y_, w, h, style): return f'<rect x="{x_}" y="{y_}" width="{w}" height="{h}" {style}/>'
    box = lambda x_, y_, w, h: r(x_, y_, w, h, 'style="fill:none"')
    def corner(x_, y_, cx, cy):
        inner = box(x_, y_, C, C if cy < 0 else BH)
        if bg:
            h = C if cy < 0 else BH
            # quarter-rounded fill
            ax, ay = (x_ + C, y_) if cy < 0 else (x_ + C, y_ + h)
            if cy < 0:
                d = f'M {x_+C if cx<0 else x_},{y_} A {C},{C} 0 0 {0 if cx<0 else 1} {x_ if cx<0 else x_+C},{y_+C} L {x_+C if cx<0 else x_},{y_+C} Z'
            else:
                d = f'M {x_ if cx<0 else x_+C},{y_} L {x_ if cx<0 else x_+C},{y_+h-C} A {C},{C} 0 0 {0 if cx<0 else 1} {x_+C if cx<0 else x_},{y_+h} L {x_+C if cx<0 else x_},{y_} Z'
            inner += f'<path d="{d}" {f()}/>'
        return inner
    out = ''
    out += g('topleft', corner(x, y, -1, -1))
    out += g('top', r(x+C, y, E, C, f()))
    out += g('topright', corner(x+C+E, y, 1, -1))
    out += g('left', r(x, y+C, C, E, f()))
    out += g('center', r(x+C, y+C, E, E, f()))
    out += g('right', r(x+C+E, y+C, C, E, f()))
    by = y + C + E
    out += g('bottomleft', corner(x, by, -1, 1))
    bot = r(x+C, by, BW, BH, f())
    if dot:
        bot += f'<rect x="{x+C+BW/2-4}" y="{by+2}" width="8" height="4" rx="4" ry="2" style="fill:{dot};opacity:{dop}"/>'
    out += g('bottom', bot)
    out += g('bottomright', corner(x+C+BW, by, 1, 1))
    return out
new = '<g id="slate-tasks">'
for i, (st, (dot, dop, bg)) in enumerate(states.items()):
    new += frame(st, 200, 2 + i*40, dot, dop, bg)
    new += f'<rect id="{st}-hint-stretch-borders" x="390" y="{2+i*40}" width="2" height="2" style="fill:#f0f"/>'
new += '<rect id="hint-stretch-borders" x="394" y="2" width="2" height="2" style="fill:#f0f"/></g>'
i = s.rfind('</svg>'); s = s[:i] + new + '\n' + s[i:]
open(out, 'w').write(s)
