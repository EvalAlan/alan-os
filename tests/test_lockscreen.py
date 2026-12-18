"""Tests for src/lockscreen.py: the Alan-OS lock screen generated from Plasma's own QML.

Run: python3 -I -m unittest discover -s tests -v   (from the repo root)
"""
import importlib.util
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "fixtures" / "lockscreen"


def load_module():
    spec = importlib.util.spec_from_file_location("lockscreen", ROOT / "src" / "lockscreen.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def read_palette(name):
    pal = {}
    for line in (ROOT / name).read_text().splitlines():
        m = re.match(r"\s*([A-Z_]+)=(\S+)", line)
        if m:
            pal[m.group(1)] = m.group(2)
    return pal


class PatchTests(unittest.TestCase):
    def setUp(self):
        self.mod = load_module()
        self.tmp = Path(tempfile.mkdtemp())
        self.out = self.tmp / "out"

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def patch(self, palette_file="palette.env", src=FIXTURE):
        self.mod.patch(src, self.out, read_palette(palette_file))

    def test_patch_produces_card(self):
        self.patch()
        main = (self.out / "MainBlock.qml").read_text()
        self.assertIn("radius: 18", main)
        self.assertIn('Qt.alpha("#283444", 0.55)', main)
        self.assertIn('"#1fc9b3"', main)  # teal focus ring

    def test_clock_size(self):
        self.patch()
        ui = (self.out / "LockScreenUi.qml").read_text()
        self.assertIn("id: clock", ui)
        self.assertIn("font.pixelSize: 96", ui)
        self.assertIn("font.weight: Font.Light", ui)
        self.assertNotIn("        Clock {", ui)

    def test_password_field_kept(self):
        self.patch()
        before = (FIXTURE / "MainBlock.qml").read_text()
        after = (self.out / "MainBlock.qml").read_text()
        for ident in re.findall(r"\bid:\s*(\w+)", before):
            self.assertRegex(after, rf"\bid:\s*{ident}\b")
        self.assertIn("property alias passwordInputVisible: passwordLayout.visible", after)
        self.assertNotRegex(after, r"passwordBox[^\n]*visible:\s*false")

    def test_light_palette_values_used(self):
        self.patch("palette-light.env")
        main = (self.out / "MainBlock.qml").read_text()
        self.assertIn('Qt.alpha("#c9d5e4", 0.70)', main)
        self.assertIn('"#0f9e8c"', main)
        self.assertIn('"#0f172a"', main)  # dark text on the light card

    def test_missing_anchor_raises(self):
        broken = self.tmp / "broken"
        shutil.copytree(FIXTURE, broken)
        ui = broken / "LockScreenUi.qml"
        ui.write_text(ui.read_text().replace("        Clock {", "        Klock {"))
        with self.assertRaises(self.mod.AnchorError) as cm:
            self.patch(src=broken)
        self.assertEqual(cm.exception.name, "clock")
        self.assertFalse(self.out.exists())

    def test_qmldir_and_unchanged_files_copied(self):
        self.patch()
        for name in ("qmldir", "config.xml", "PasswordSync.qml"):
            self.assertEqual((FIXTURE / name).read_bytes(), (self.out / name).read_bytes(), name)

    def test_media_controls_glass(self):
        self.patch()
        media = (self.out / "MediaControls.qml").read_text()
        self.assertIn("radius: 18", media)
        self.assertIn("visible: instantiator.count > 0", media)


class CliTests(unittest.TestCase):
    def test_cli_exit_3_on_missing_anchor(self):
        tmp = Path(tempfile.mkdtemp())
        try:
            broken = tmp / "broken"
            shutil.copytree(FIXTURE, broken)
            (broken / "MainBlock.qml").write_text("SessionManagementScreen {}\n")
            env = dict(os.environ, **read_palette("palette.env"))
            r = subprocess.run(["python3", "-I", str(ROOT / "src" / "lockscreen.py"), str(broken), str(tmp / "out")],
                               env=env, capture_output=True, text=True)
            self.assertEqual(r.returncode, 3)
            self.assertIn("lock screen: anchor not found:", r.stderr)
            self.assertFalse((tmp / "out").exists())
        finally:
            shutil.rmtree(tmp)


class BuildTests(unittest.TestCase):
    def test_build_skips_on_patch_failure(self):
        tmp = Path(tempfile.mkdtemp())
        try:
            broken = tmp / "lockscreen"
            shutil.copytree(FIXTURE, broken)
            (broken / "MainBlock.qml").write_text("SessionManagementScreen {}\n")
            work = tmp / "repo"
            shutil.copytree(ROOT, work, ignore=shutil.ignore_patterns(".git", "build", ".superpowers"))
            r = subprocess.run(["bash", "build.sh"], cwd=work, capture_output=True, text=True,
                               env=dict(os.environ, ALANOS_LOCKSCREEN_SRC=str(broken)))
            self.assertEqual(r.returncode, 0, r.stderr[-2000:])
            self.assertIn("lock screen: anchor not found", r.stderr)
            self.assertFalse((work / "build" / "lockscreen").exists())
        finally:
            shutil.rmtree(tmp)


if __name__ == "__main__":
    unittest.main()
