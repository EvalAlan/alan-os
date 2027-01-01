#!/usr/bin/env python3
"""Alan-OS optional Omarchy-style shortcuts for KDE Plasma 6.
   keys.py apply   -- set the shortcuts live (no logout needed), saving the old ones
   keys.py undo    -- put back what was there before
   keys.py list    -- print the key list
"""
import json, os, shutil, subprocess, sys

HOME = os.path.expanduser("~")
APPS = f"{HOME}/.local/share/applications"
STATE = f"{HOME}/.local/state/alanos/keys-backup.json"
KEYS_TXT = f"{HOME}/.local/share/alanos/keys.txt"
BIN = f"{HOME}/.local/bin"
MODES = f"{os.environ.get('XDG_DATA_HOME') or HOME + '/.local/share'}/alanos/bin"   # installed by setup/modes.sh

# --- KDE actions: (component, component name, action, action name, keys, mode)
# mode "set" replaces the action's keys; "add" keeps its existing keys too.
KDE = [
    # Navigating
    ("kwin", "KWin", "Overview", "Toggle Overview", ["Meta+Ctrl+S"], "set"),       # Super+W/S belong to apps (keyd)
    ("kwin", "KWin", "Window Fullscreen", "Make Window Fullscreen", ["Meta+Ctrl+F"], "add"),
    ("kwin", "KWin", "Window Maximize", "Maximize Window", ["Meta+Ctrl+M"], "add"),
    ("kwin", "KWin", "Edit Tiles", "Toggle Tiles Editor", ["Meta+Alt+T"], "set"),            # was Meta+T
    ("plasmashell", "plasmashell", "previous activity", "Walk through activities (Reverse)", [], "set"),  # frees Meta+Shift+A
    ("kwin", "KWin", "Window Above Other Windows", "Keep Window Above Others", ["Meta+Ctrl+O"], "add"),
    ("kwin", "KWin", "Switch Window Left", "Switch to Window to the Left", ["Meta+Left"], "set"),
    ("kwin", "KWin", "Switch Window Right", "Switch to Window to the Right", ["Meta+Right"], "set"),
    ("kwin", "KWin", "Switch Window Up", "Switch to Window Above", ["Meta+Up"], "set"),
    ("kwin", "KWin", "Switch Window Down", "Switch to Window Below", ["Meta+Down"], "set"),
    ("kwin", "KWin", "Window Quick Tile Left", "Quick Tile Window to the Left", ["Meta+Alt+Left"], "set"),
    ("kwin", "KWin", "Window Quick Tile Right", "Quick Tile Window to the Right", ["Meta+Alt+Right"], "set"),
    ("kwin", "KWin", "Window Quick Tile Top", "Quick Tile Window to the Top", ["Meta+Alt+Up"], "set"),
    ("kwin", "KWin", "Window Quick Tile Bottom", "Quick Tile Window to the Bottom", ["Meta+Alt+Down"], "set"),
    ("kwin", "KWin", "Walk Through Windows", "Walk Through Windows", ["Alt+Tab"], "set"),               # frees Meta+Tab
    ("kwin", "KWin", "Walk Through Windows (Reverse)", "Walk Through Windows (Reverse)", ["Alt+Shift+Tab"], "set"),
    ("kwin", "KWin", "Switch to Next Desktop", "Switch to Next Desktop", ["Meta+Tab"], "set"),
    ("kwin", "KWin", "Switch to Previous Desktop", "Switch to Previous Desktop", ["Meta+Shift+Tab"], "set"),
] + [
    ("kwin", "KWin", f"Switch to Desktop {n}", f"Switch to Desktop {n}", [f"Meta+{n}"], "add") for n in range(1, 5)
] + [
    ("kwin", "KWin", f"Window to Desktop {n}", f"Window to Desktop {n}", [f"Meta+Alt+{n}"], "add") for n in range(1, 5)
] + [
    ("plasmashell", "plasmashell", f"activate task manager entry {n}", f"Activate Task Manager Entry {n}", [], "set") for n in range(1, 5)
] + [
    ("kwin", "KWin", "view_zoom_in", "Zoom In", ["Meta+Ctrl+Z"], "add"),
    ("kwin", "KWin", "view_actual_size", "Zoom to Actual Size", ["Meta+Ctrl+Alt+Z"], "add"),
    ("kwin", "KWin", "Activate Window Demanding Attention", "Activate Window Demanding Attention", [], "set"),  # frees Meta+Ctrl+A
    # System
    ("ksmserver", "Session Management", "Lock Session", "Lock Session", ["Meta+Ctrl+L"], "add"),
    ("ksmserver", "Session Management", "Log Out", "Show Logout Screen", ["Meta+Escape"], "add"),
    ("plasmashell", "plasmashell", "show-on-mouse-pos", "Show Clipboard Items at Mouse Position", ["Meta+Ctrl+V"], "set"),
    ("kwin", "KWin", "Toggle Night Color", "Suspend/Resume Night Light", [], "set"),   # Alan-OS's own below follows the schedule
]

# --- App launchers: (id, key, name, command). Picks the first installed app of each kind;
# a launcher whose app isn't installed is skipped. Override or add your own in
# ~/.config/alanos/launchers.conf:
#     browser = brave --new-window              (replace a built-in launcher's command)
#     notes = Meta+Shift+N | Notes | obsidian   (add a launcher: key | name | command)
#     youtube = none                             (turn one off)
def first(*cmds):
    for c in cmds:
        if shutil.which(c.split()[0]):
            return c
    return None

TERM = first("ghostty", "kitty", "alacritty", "wezterm", "foot", "konsole")
RUN = {"ghostty": "ghostty -e", "kitty": "kitty", "alacritty": "alacritty -e", "wezterm": "wezterm start --",
       "foot": "foot", "konsole": "konsole -e"}.get(TERM)
BROWSER = first("firefox", "brave", "brave-browser", "chromium", "google-chrome-stable", "vivaldi-stable", "zen-browser")
PRIVATE = BROWSER and (f"{BROWSER} --private-window" if BROWSER in ("firefox", "zen-browser") else f"{BROWSER} --incognito")
LAUNCH = [
    ("terminal", "Meta+Return", "Terminal", TERM),
    ("browser", "Meta+Shift+Return", "Browser", BROWSER),
    ("browser-private", "Meta+Shift+Alt+B", "Browser (private)", PRIVATE),
    ("files", "Meta+Shift+F", "File manager", first("dolphin", "nautilus", "nemo", "thunar", "cosmic-files")),
    ("activity", "Meta+Ctrl+T", "Activity monitor", f"{RUN} btop" if RUN and shutil.which("btop") else first("plasma-systemmonitor")),
    ("audio", "Meta+Ctrl+A", "Audio controls", first("pavucontrol", "pwvucontrol") or "systemsettings kcm_pulseaudio"),
    ("bluetooth", "Meta+Ctrl+B", "Bluetooth", "systemsettings kcm_bluetooth"),
    ("network", "Meta+Ctrl+W", "Network", "systemsettings kcm_networkmanagement"),
    ("emoji", "Meta+Ctrl+E", "Emoji picker", "plasma-emojier"),
    ("keys", "Meta+Slash", "Show keyboard shortcuts", f"{BIN}/alanos-keys"),
    ("bar", "Meta+Shift+Space", "Toggle the menu bars", f"{BIN}/alanos-toggle-bar"),
    ("nightlight", "Meta+Ctrl+N", "Night Light now / off until sunset", f"{MODES}/alanos-nightlight toggle"),
    ("focus", "Meta+Ctrl+D", "Focus mode", f"{MODES}/alanos-focus"),
    ("idle", "Meta+Ctrl+I", "Toggle stay awake", f"{BIN}/alanos-toggle-idle"),
]

def load_local():
    path = f"{HOME}/.config/alanos/launchers.conf"
    if not os.path.exists(path):
        return
    for line in open(path):
        line = line.strip()
        if line.startswith("#") or "=" not in line:
            continue
        ident, val = (x.strip() for x in line.split("=", 1))
        if "|" in val:
            key, name, cmd = (x.strip() for x in val.split("|", 2))
            entry = (ident, key, name, cmd)
        else:
            old = next((e for e in LAUNCH if e[0] == ident), None)
            if not old:
                continue
            entry = (ident, old[1], old[2], None if val == "none" else val)
        LAUNCH[:] = [e for e in LAUNCH if e[0] != ident] + [entry]

load_local()
LAUNCH = [e for e in LAUNCH if e[3]]

# Shortcuts Alan-OS already had, listed in the help for completeness.
EXISTING = [
    ("Meta / Meta+Space", "Search and launch apps"), ("Meta+Shift+3 / 4 / 5", "Screenshot: screen / area / tool"),
    ("Meta+Print", "Screenshot window"), ("Top-left corner", "Window overview"),
    ("Meta+Alt+Return / Meta+Alt+keypad Enter", "Arrange workspace or toggle Herdr"),
    ("Meta+. ", "Emoji picker (KDE default)"),
    ("Super+C / V / X / A", "Copy / paste / cut / select all (Mac-style, keyd)"),
    ("Super+Z / Shift+Z", "Undo / redo"), ("Super+S / O / N / P / F / R", "Save / open / new / print / find / reload"),
    ("Super+T / Shift+T / W / L / Q", "New tab / reopen tab / close / address bar / quit"),
    ("Super+K", "Link or search box (in apps)"), ("Super+= / - / 0", "Zoom in / out / reset (in apps)"),
    ("In terminals", "Super+C/V copy/paste, Super+T/W tabs, Super+K clear; Ctrl+C still interrupts"),
]

MOD = {"Meta": 0x10000000, "Ctrl": 0x04000000, "Alt": 0x08000000, "Shift": 0x02000000}
KEY = {"Return": 0x01000004, "Escape": 0x01000000, "Tab": 0x01000001, "Space": 0x20, "Slash": 0x2F,
       "Left": 0x01000012, "Up": 0x01000013, "Right": 0x01000014, "Down": 0x01000015, "Print": 0x01000009}

def code(seq):
    parts = seq.split("+"); c = 0
    for p in parts[:-1]: c |= MOD[p]
    k = parts[-1]
    if k in KEY: c |= KEY[k]
    elif len(k) == 1: c |= ord(k.upper())
    else: raise ValueError(seq)
    return c

def gdbus(method, *args):
    out = subprocess.run(["gdbus", "call", "--session", "--dest", "org.kde.kglobalaccel", "--object-path",
                          "/kglobalaccel", "--method", f"org.kde.KGlobalAccel.{method}", *args],
                         capture_output=True, text=True)
    if out.returncode: raise RuntimeError(out.stderr.strip())
    return out.stdout.strip()

def aid(comp, cname, act, aname):
    return "[" + ",".join(json.dumps(x) for x in (comp, act, cname, aname)) + "]"

def get_keys(a):   # returns list of int codes (first int of each key)
    out = gdbus("shortcutKeys", a)
    import re
    return [int(m) for m in re.findall(r"\(\[(\d+)", out) if int(m)]

def set_keys(a, codes):
    arr = "@a(ai) [" + ",".join(f"([{c},0,0,0],)" for c in codes) + "]"
    gdbus("doRegister", a)
    gdbus("setForeignShortcutKeys", a, arr)

def write_keys_txt():
    os.makedirs(os.path.dirname(KEYS_TXT), exist_ok=True)
    nice = lambda s: s.replace("Meta", "Super").replace("Slash", "/").replace("Return", "Enter")
    lines = ["Alan-OS keyboard shortcuts   (Super+/ opens this, q closes)", ""]
    lines.append("Windows and desktops")
    for comp, cname, act, aname, keys, mode in KDE:
        if keys: lines.append(f"  {nice(' / '.join(keys)):28} {aname}")
    lines += ["", "Apps and tools"]
    lines += [f"  {nice(k):28} {name}" for _, k, name, _ in LAUNCH]
    lines += ["", "Already in Alan-OS"]
    lines += [f"  {nice(k.strip()):28} {d}" for k, d in EXISTING]
    open(KEYS_TXT, "w").write("\n".join(lines) + "\n")
    return "\n".join(lines)

def remove_launchers(keep=()):
    """Remove Alan-OS launcher files (and their keys) except the ids in keep."""
    for f in os.listdir(APPS) if os.path.isdir(APPS) else []:
        if f.startswith("alanos-key-") and f.endswith(".desktop") and f[11:-8] not in keep:
            set_keys(aid(f, "", "_launch", "Launch"), [])
            os.remove(f"{APPS}/{f}")

def apply():
    if os.path.exists(STATE):
        print("Updating (keeping the backup of your original shortcuts)."); backup = json.load(open(STATE))
    else:
        backup = {}
    # helper scripts
    here = os.path.dirname(os.path.abspath(__file__))
    os.makedirs(BIN, exist_ok=True)
    for f in os.listdir(f"{here}/bin"):
        dst = f"{BIN}/{f}"; open(dst, "w").write(open(f"{here}/bin/{f}").read()); os.chmod(dst, 0o755)
    # Keys can only be taken once another action has let go of them, so apply in passes.
    want = {}
    for comp, cname, act, aname, keys, mode in KDE:
        a = aid(comp, cname, act, aname)
        old = get_keys(a)
        backup.setdefault(a, old)
        new = [code(k) for k in keys]
        if mode == "add": new = backup[a] + [c for c in new if c not in backup[a]]
        want[a] = new
    for _ in range(4):
        pending = [a for a, w in want.items() if sorted(get_keys(a)) != sorted(w)]
        if not pending: break
        for a in pending: set_keys(a, want[a])
    bad = [a for a, w in want.items() if sorted(get_keys(a)) != sorted(w)]
    for a in bad: print("Could not set:", a)
    remove_launchers(keep={e[0] for e in LAUNCH})
    os.makedirs(APPS, exist_ok=True)
    for ident, key, name, cmd in LAUNCH:
        with open(f"{APPS}/alanos-key-{ident}.desktop", "w") as f:
            f.write(f"[Desktop Entry]\nType=Application\nName=Alan-OS: {name}\nExec={cmd}\n"
                    f"Icon=input-keyboard\nNoDisplay=true\nX-KDE-Shortcuts={key}\n")
    subprocess.run(["kbuildsycoca6"], capture_output=True)
    for ident, key, name, cmd in LAUNCH:   # KDE remembers launcher keys, so set them explicitly too
        set_keys(aid(f"alanos-key-{ident}.desktop", f"Alan-OS: {name}", "_launch", "Launch"), [code(key)])
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    json.dump(backup, open(STATE, "w"), indent=1)
    write_keys_txt()
    print("Omarchy-style keys applied. Super+/ shows the list.")

def undo():
    if not os.path.exists(STATE): print("Nothing to undo."); return
    for a, codes in json.load(open(STATE)).items(): set_keys(a, codes)
    remove_launchers()
    subprocess.run(["kbuildsycoca6"], capture_output=True)
    os.remove(STATE)
    print("Previous shortcuts restored.")

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    {"apply": apply, "undo": undo, "list": lambda: print(write_keys_txt())}[cmd]()
