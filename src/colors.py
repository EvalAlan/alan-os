# Alan-OS colour schemes, generated from Breeze Dark / Breeze Light.
# Usage: colors.py BREEZE.colors OUT.colors NAME      (VARIANT=dark|light from the palette)
import os, re, sys
E = os.environ.get
def rgb(h): h = h.lstrip('#'); return ','.join(str(int(h[i:i+2], 16)) for i in (0, 2, 4))
BAR, ACC, ACCD = rgb(E('BAR_COLOR')), rgb(E('ACCENT_COLOR')), rgb(E('ACCENT_DARK'))
WIN, VIEW, VALT = rgb(E('WINDOW_COLOR')), rgb(E('VIEW_COLOR')), rgb(E('VIEW_ALT_COLOR'))
if E('VARIANT', 'dark') == 'dark':
    mp = {'41,44,48': BAR, '39,44,49': BAR,            # header, buttons, active title bar
          '32,35,38': WIN, '32,36,40': WIN,            # window, inactive title bar
          '29,31,34': VALT, '20,22,24': VIEW,          # views
          '61,174,233': ACC, '30,87,116': ACCD}        # accent
else:
    BTN, TIP, ALT = rgb(E('BUTTON_COLOR')), rgb(E('TOOLTIP_COLOR')), rgb(E('WINDOW_ALT_COLOR'))
    mp = {'222,224,226': BAR,                          # header / title bars
          '227,229,231': ALT,                          # alternates, WM title bar
          '239,240,241': WIN, '252,252,252': BTN,
          '247,247,247': TIP, '255,255,255': VIEW,
          '61,174,233': ACC, '163,212,250': ACCD,      # accent and its light tint
          '42,46,50': rgb(E('DARK_SURFACE', '#1e2734')), '27,30,32': rgb(E('DARK_SURFACE_ALT', '#151c26'))}
s = open(sys.argv[1]).read()
s = re.sub(r'=(\d+,\d+,\d+)', lambda m: '=' + mp.get(m.group(1), m.group(1)), s)
s = re.sub(r'(?m)^Name\[.*\n', '', s)
s = re.sub(r'(?m)^Name=.*$', 'Name=' + sys.argv[3], s)
if E('VARIANT') == 'light':   # WM title bar follows the bar colour too
    s = re.sub(r'(?m)^(activeBackground|activeBlend)=.*$', lambda m: m.group(1) + '=' + BAR, s)
open(sys.argv[2], 'w').write(s)
