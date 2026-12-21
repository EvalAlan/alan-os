"""Tests for src/icons.py, the Alan-OS icon theme builder.
Run: python3 -I -m unittest discover -s tests -v
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "src" / "icons.py"
FOLDER = '<svg xmlns="http://www.w3.org/2000/svg"><path fill="#46a2d7"/><path fill="#60C0F0"/></svg>'


class IconThemeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        self.data = self.tmp / "data"
        self.out = self.tmp / "out"

    def build(self, whitesur=True):
        if whitesur:
            places = self.data / "icons/WhiteSur/places/scalable"
            places.mkdir(parents=True)
            (places / "folder.svg").write_text(FOLDER)
        env = dict(os.environ, XDG_DATA_HOME=str(self.data), XDG_DATA_DIRS=str(self.tmp / "none"))
        subprocess.run([sys.executable, "-I", str(SCRIPT), str(self.out), "Alan-OS", "WhiteSur-dark"],
                       env=env, check=True, capture_output=True)

    def test_dolphin_gets_the_slate_folder_not_the_finder_face(self):
        self.build()
        dolphin = self.out / "apps/scalable/org.kde.dolphin.svg"
        self.assertEqual(dolphin.read_text(), (self.out / "places/scalable/folder.svg").read_text())
        self.assertIn("#4a6788", dolphin.read_text())
        index = (self.out / "index.theme").read_text()
        self.assertIn("Directories=places/scalable,apps/scalable", index)
        self.assertIn("[apps/scalable]\nSize=64\nContext=Applications", index)

    def test_breeze_fallback_leaves_dolphin_alone(self):
        self.build(whitesur=False)
        self.assertFalse((self.out / "apps").exists())
        self.assertIn("Directories=places/scalable\n", (self.out / "index.theme").read_text())


if __name__ == "__main__":
    unittest.main()
