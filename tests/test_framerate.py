"""Tests for the System Display's frame-rate helper (contents/code/framerate.py).
Run: python3 -I -m unittest discover -s tests -v
"""
import importlib.util
import os
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location(
    "framerate", ROOT / "widgets" / "org.alanos.sysdisplay" / "contents" / "code" / "framerate.py")
framerate = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True   # keep __pycache__ out of the widget package
spec.loader.exec_module(framerate)


class LineTests(unittest.TestCase):
    def test_line(self):
        self.assertEqual(framerate.line("World of Warcraft", "143.96", 1000.04), "1000.0 144.0 World of Warcraft\n")

    def test_title_on_one_line(self):
        self.assertEqual(framerate.line("a\nb\t c", "60", 1), "1.0 60.0 a b c\n")

    def test_long_title_cut(self):
        self.assertEqual(len(framerate.line("x" * 200, "60", 1).split(" ", 2)[2]), 81)

    def test_bad_fps(self):
        for bad in ("", "abc", "nan", "-1"):
            self.assertIsNone(framerate.line("t", bad, 1), bad)

    def test_write_replaces_whole_file(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "alanos-framerate")
            framerate.write(p, "1.0 60.0 old title that is long\n")
            framerate.write(p, "2.0 144.0 new\n")
            self.assertEqual(Path(p).read_text(), "2.0 144.0 new\n")
            self.assertEqual(os.listdir(d), ["alanos-framerate"])


class SteamTests(unittest.TestCase):
    def proc(self, d, pid, env):
        os.makedirs(f"{d}/{pid}")
        Path(f"{d}/{pid}/environ").write_bytes(b"\0".join(env) + b"\0")

    def test_steam_game(self):
        with tempfile.TemporaryDirectory() as d:
            self.proc(d, 10, [b"HOME=/home/a", b"SteamGameId=2357570"])
            self.proc(d, 11, [b"SteamAppId=0", b"PATH=/bin"])      # the Steam client
            self.proc(d, 12, [b"HOME=/home/a"])
            self.assertTrue(framerate.steam_game("10", d))
            self.assertFalse(framerate.steam_game("11", d))
            self.assertFalse(framerate.steam_game("12", d))
            self.assertFalse(framerate.steam_game("99", d))         # gone
            self.assertFalse(framerate.steam_game("x", d))

    def test_wanted(self):
        with tempfile.TemporaryDirectory() as d:
            self.proc(d, 10, [b"SteamAppId=440"])
            self.proc(d, 12, [b"HOME=/home/a"])
            cache = {}
            self.assertTrue(framerate.wanted("10", "0", cache, d))   # windowed Steam game
            self.assertFalse(framerate.wanted("12", "0", cache, d))  # windowed anything else
            self.assertTrue(framerate.wanted("12", "1", cache, d))   # full screen anything
            self.assertEqual(cache, {"10": True, "12": False})


if __name__ == "__main__":
    unittest.main()
