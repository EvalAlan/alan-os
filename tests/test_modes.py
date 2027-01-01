"""Night Light, Focus mode, Game mode and the Dolphin shortcut, with the desktop faked.
Run: python3 -I -m unittest discover -s tests -v
"""
import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

MODES = Path(__file__).resolve().parent.parent / "setup" / "modes"
sys.dont_write_bytecode = True


def module(file):
    loader = importlib.machinery.SourceFileLoader(file.replace("-", "_").replace(".", "_"), str(MODES / file))
    m = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    loader.exec_module(m)
    return m


night, mode, dolphin = module("alanos-nightlight"), module("alanos-mode"), module("dolphin-space.py")
dock = module("alanos-dock-edit")
NOW = 1_800_000_000


class Desktop:
    """KWin's settings and Night Light state, and the timer."""

    def __init__(self, **kwin):
        self.conf = {"Active": "true", "NightTemperature": "3400"}
        self.kwin = {"daylight": True, "scheduledTransitionDateTime": NOW + 3600,
                     "scheduledTransitionDuration": 1_800_000, **kwin}
        self.timer = None

    def run(self, *cmd):
        out = ""
        if cmd[0] == "kreadconfig6":
            out = self.conf.get(cmd[cmd.index("--key") + 1], cmd[-1])
        elif cmd[0] == "kwriteconfig6":
            self.conf[cmd[-2]] = cmd[-1]
        elif cmd[0] == "busctl":
            out = json.dumps({"data": [{k: {"data": v} for k, v in self.kwin.items()}]})
        elif cmd[0] == "systemd-run":
            self.timer = next(int(a.split("@")[1]) for a in cmd if a.startswith("--on-calendar"))
        elif cmd[:2] == ("systemctl", "--user"):
            self.timer = None
        return subprocess.CompletedProcess(cmd, 0, out, "")


class NightLight(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        night.STATE = d.name + "/alanos/nightlight"

    def desktop(self, **kwin):
        d = Desktop(**kwin)
        night.run = d.run
        return d

    def test_by_day_warm_now_then_back_to_the_schedule(self):
        d = self.desktop()
        night.toggle(NOW)
        self.assertEqual((d.conf["Mode"], d.conf["Active"]), ("Constant", "true"))
        self.assertEqual(d.timer, NOW + 3600 + 1800)      # once the sunset change is complete
        self.assertEqual(night.status(NOW)["text"], "On until sunrise")
        night.tick(NOW + 5401)
        self.assertEqual(d.conf["Mode"], "DarkLight")
        self.assertIsNone(night.override())

    def test_at_night_off_until_sunset(self):
        d = self.desktop(daylight=False)
        night.toggle(NOW)
        self.assertEqual(d.conf["Active"], "false")
        self.assertEqual(night.status(NOW)["text"], "Off until sunset")
        night.tick(NOW + 5401)
        self.assertEqual(d.conf["Active"], "true")

    def test_again_cancels(self):
        for daylight in (True, False):
            d = self.desktop(daylight=daylight)
            night.toggle(NOW)
            night.toggle(NOW + 5)
            self.assertEqual((d.conf["Mode"], d.conf["Active"], d.timer), ("DarkLight", "true", None))

    def test_login_before_and_after_the_end(self):
        d = self.desktop()
        night.toggle(NOW)
        d.timer = None                                     # a reboot loses the timer
        night.tick(NOW + 60)
        self.assertEqual((d.timer, d.conf["Mode"]), (NOW + 5400, "Constant"))
        night.tick(NOW + 90000)
        self.assertEqual(d.conf["Mode"], "DarkLight")

    def test_no_location(self):
        d = self.desktop(scheduledTransitionDateTime=0)
        self.assertEqual(night.status(NOW)["text"], "On a schedule")
        night.toggle(NOW)
        self.assertEqual(d.timer, NOW + 12 * 3600)

    def test_switched_off_altogether(self):
        d = self.desktop()
        d.conf["Active"] = "false"
        self.assertEqual(night.status(NOW)["text"], "Off")
        night.toggle(NOW)
        self.assertEqual((d.conf["Mode"], d.conf["Active"]), ("Constant", "true"))

    def test_tick_leaves_the_users_settings_alone(self):
        d = self.desktop()
        d.conf["Active"] = "false"
        night.tick(NOW)
        self.assertEqual(d.conf["Active"], "false")

    def test_status_times(self):
        self.desktop()
        self.assertRegex(night.status(NOW)["text"], r"^Starts at [1-9]\d?:\d\d [AP]M$")
        self.desktop(daylight=False)
        s = night.status(NOW)
        self.assertRegex(s["text"], r"^On until [1-9]\d?:\d\d [AP]M$")
        self.assertTrue(s["warm"])


OUTPUTS = [{"name": "DP-1", "enabled": True, "connected": True, "priority": 2, "brightness": 1},
           {"name": "DP-2", "enabled": True, "connected": True, "priority": 1, "brightness": 0.8},
           {"name": "HDMI-A-1", "enabled": True, "connected": True, "priority": 3, "brightness": 0.2},
           {"name": "DP-9", "enabled": False, "connected": True, "priority": 0, "brightness": 1}]


class Focus(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        mode.STATE = d.name
        mode.log = lambda *a: None
        self.calls, self.unplugged = [], None

        def run(*cmd):
            self.calls.append(cmd)
            if cmd == ("kscreen-doctor", "-j"):
                return json.dumps({"outputs": OUTPUTS})
            if cmd[0] == "kscreen-doctor" and self.unplugged and self.unplugged in cmd[1]:
                raise RuntimeError("no such output")
            if "evaluateScript" in cmd and "print" in cmd[-1]:
                return json.dumps({"data": ["[106,138]\n"]})
            return "DP-2\n" if cmd[0] == "kreadconfig6" else ""
        mode.run = run

    def levels(self):
        return [c[1] for c in self.calls if c[0] == "kscreen-doctor" and c[1] != "-j"]

    def test_side_screens(self):
        self.assertEqual(mode.side_screens(OUTPUTS, "DP-2"), {"DP-1": 100, "HDMI-A-1": 20})
        self.assertEqual(mode.side_screens(OUTPUTS, ""), {"DP-1": 100, "HDMI-A-1": 20})   # the primary is the centre
        self.assertEqual(mode.side_screens(OUTPUTS[1:2], "DP-2"), {})
        self.assertEqual(mode.side_screens([], "DP-2"), {})

    def test_on_and_off(self):
        mode.focus_start()
        # a screen already dimmer than 30% isn't brightened
        self.assertEqual(self.levels(), ["output.DP-1.brightness.30", "output.HDMI-A-1.brightness.20"])
        self.assertTrue(any("autohide" in c[-1] and "[106, 138]" in c[-1] for c in self.calls))
        self.assertTrue(any(c[-1] == "Alan-OS Bring Terminal Forward" for c in self.calls))
        self.calls.clear()
        mode.focus_restore()
        self.assertEqual(self.levels(), ["output.DP-1.brightness.100", "output.HDMI-A-1.brightness.20"])
        self.assertTrue(any('"none"' in c[-1] for c in self.calls))
        self.calls.clear()
        mode.focus_restore()                                # nothing left to undo
        self.assertEqual(self.calls, [])

    def test_screen_unplugged_meanwhile(self):
        mode.focus_start()
        self.calls.clear()
        self.unplugged = "DP-1"
        mode.focus_restore()
        self.assertIn("output.HDMI-A-1.brightness.20", self.levels())
        self.assertEqual(mode.load("focus"), {})


class Game(unittest.TestCase):
    def setUp(self):
        self.log, self.alive = [], set()
        self.games = mode.Games(lambda: self.log.append("start"), lambda: self.log.append("stop"), lambda p: p in self.alive)

    def test_start_and_stop(self):
        self.games.window("5", 0)
        self.assertEqual(self.log, [])                      # not a game
        self.alive = {"7"}
        self.games.window("7", 1)
        self.games.window("7", 2)
        self.games.check(50)
        self.assertEqual(self.log, ["start"])
        self.alive = set()
        self.games.check(53)
        self.assertEqual(self.log, ["start"])
        self.games.check(66)
        self.games.check(99)
        self.assertEqual(self.log, ["start", "stop"])

    def test_launcher_closes_before_the_game_opens(self):
        self.alive = {"7"}
        self.games.window("7", 0)
        self.alive = set()
        self.games.check(3)
        self.alive = {"8"}
        self.games.window("8", 10)
        self.games.check(40)
        self.assertEqual(self.log, ["start"])

    def test_is_game(self):
        bnet = b"C:\\Program Files (x86)\\Battle.net\\Battle.net.exe"
        wow = b"C:\\Program Files (x86)\\World of Warcraft\\_retail_\\Wow.exe"
        lutris, steam = b"LUTRIS_GAME_UUID=ab-1\0SteamGameId=0\0", b"A=b=c\0SteamGameId=2357570\0"
        cases = [("Steam game", steam, b"/games/tq2.exe", True), ("Steam client", b"SteamAppId=0\0", b"/usr/bin/steam", False),
                 ("other program", b"HOME=/\0", b"/usr/bin/kate", False), ("WoW", lutris, wow, True),
                 ("Hearthstone", lutris, b"C:\\x\\Hearthstone.exe", True), ("Battle.net", lutris, bnet, False),
                 ("its updater", lutris, b"C:\\ProgramData\\Battle.net\\Agent\\Agent.exe", False),
                 ("launcher", lutris, b"C:\\x\\Hearthstone Beta Launcher.exe", False),
                 ("Battle.net through Steam", steam, bnet, False), ("Wine desktop", lutris, b"C:\\windows\\explorer.exe", False),
                 ("native Lutris game", lutris, b"/opt/game/game.x86_64", True), ("own game", b"", b"/opt/My Emu", True),
                 ("own ignore", lutris, b"C:\\x\\Helper Tool.exe", False)]
        with tempfile.TemporaryDirectory() as d:
            conf = d + "/games.conf"
            Path(conf).write_text("# mine\ngame = my emu\nignore = Helper*.exe\nnonsense\ngame =\n")
            for n, (label, env, cmd, want) in enumerate(cases, 10):
                os.makedirs(f"{d}/{n}")
                Path(f"{d}/{n}/environ").write_bytes(env)
                Path(f"{d}/{n}/cmdline").write_bytes(cmd + b"\0-uid\0x\0")
                self.assertEqual(mode.is_game(str(n), d, conf), want, label)
            self.assertFalse(mode.is_game("99", d, conf))
            self.assertFalse(mode.is_game("x", d, conf))
            self.assertTrue(mode.is_game("13", d, d + "/missing"))


class Dolphin(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.path = d.name + "/dolphin/dolphinui.rc"

    def keys(self):
        return {a.get("name"): a.get("shortcut") for a in ET.parse(self.path).iter("Action")}

    def test_new_file_and_undo(self):
        self.assertTrue(dolphin.edit(self.path))
        self.assertEqual(self.keys(), dolphin.WANTED)
        self.assertFalse(dolphin.edit(self.path))           # a second install changes nothing
        dolphin.edit(self.path, undo=True)
        self.assertEqual(self.keys(), {})

    def test_own_shortcuts_kept(self):
        os.makedirs(os.path.dirname(self.path))
        xml = ('<gui name="dolphin" version="50"><MenuBar/><ActionProperties scheme="Default">'
               '<Action name="toggle_selection_mode" shortcut="F9"/></ActionProperties></gui>')
        Path(self.path).write_text(xml)
        self.assertFalse(dolphin.edit(self.path))
        dolphin.edit(self.path, undo=True)
        self.assertEqual(self.keys(), {"toggle_selection_mode": "F9"})


class DockEdit(unittest.TestCase):
    CONF = '[General]\nautoHide=false\nlaunchers="a.b;launcher-separator;c"\nscreen=1\n'

    def test_read_and_write(self):
        self.assertEqual(dock.pinned(self.CONF), ["a.b", "launcher-separator", "c"])
        new = dock.with_pinned(self.CONF, ["c", "a.b"])
        self.assertEqual(new, self.CONF.replace('"a.b;launcher-separator;c"', '"c;a.b"'))
        self.assertEqual(dock.pinned(dock.with_pinned(self.CONF, [])), [])
        self.assertEqual(dock.pinned(dock.with_pinned("[General]\nscreen=1\n", ["x"])), ["x"])
        for bad in ('a"b', "a;b", "a\nb"):
            with self.assertRaises(ValueError):
                dock.with_pinned(self.CONF, [bad])

    def test_apps(self):
        with tempfile.TemporaryDirectory() as d:
            for where, name, text in (("user", "x", "Name=Mine\nIcon=i\nName[de]=Nein"), ("sys", "x", "Name=Theirs"),
                                      ("sys", "h", "Name=H\nNoDisplay=true")):
                os.makedirs(f"{d}/{where}", exist_ok=True)
                Path(f"{d}/{where}/{name}.desktop").write_text(f"[Desktop Entry]\n{text}\n[Desktop Action n]\nName=Other\n")
            a = dock.apps([d + "/user", d + "/sys", d + "/none"])
            self.assertEqual((a["x"]["name"], a["x"]["icon"], a["h"]["hidden"]), ("Mine", "i", True))
            self.assertEqual(dock.shown("gone", a)["name"], "gone")        # an uninstalled app stays in the list
            self.assertEqual(dock.shown("launcher-separator", a)["name"], "Separator")

    def test_save_keeps_a_copy(self):
        with tempfile.TemporaryDirectory() as d:
            conf, calls = d + "/panel_1.conf", []
            Path(conf).write_text(self.CONF)
            real, dock.subprocess.run = dock.subprocess.run, lambda cmd, **k: calls.append(cmd[2:]) or subprocess.CompletedProcess(cmd, 0)
            try:
                dock.save(["c"], conf)
            finally:
                dock.subprocess.run = real
            self.assertEqual(dock.pinned(Path(conf).read_text()), ["c"])
            self.assertEqual(Path(conf + ".before-edit").read_text(), self.CONF)
            self.assertEqual([c[0] for c in calls], ["-q", "stop", "crystal-dock", "start"])


if __name__ == "__main__":
    unittest.main()
