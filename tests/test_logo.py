"""Tests for setup/logo.py, the distro logo installer.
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
SCRIPT = ROOT / "setup" / "logo.py"
LOGO = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">'
        '<circle cx="32" cy="32" r="28" fill="#00aa88"/></svg>\n')


@unittest.skipUnless(shutil.which("magick") or shutil.which("convert"), "needs ImageMagick")
class LogoIconTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        (self.tmp / "config/alanos").mkdir(parents=True)
        (self.tmp / "config/alanos/logo.svg").write_text(LOGO)
        self.data = self.tmp / "data"
        self.env = dict(os.environ, XDG_CONFIG_HOME=str(self.tmp / "config"), XDG_DATA_HOME=str(self.data))

    def run_logo(self, *args):
        return subprocess.run([sys.executable, "-I", str(SCRIPT), *args], env=self.env, check=True,
                              capture_output=True, text=True)

    def test_icons_mode_puts_the_logo_into_a_built_theme(self):
        # A theme rebuilt by build.sh must already carry the logo, or WhiteSur's Apple logo shows
        # through for start-here (Crystal Dock's Applications button, launchers).
        icons = self.tmp / "build/icons"
        for theme in ("AlanOS", "AlanOSLight"):
            (icons / theme / "places/scalable").mkdir(parents=True)
        self.run_logo("--icons", str(icons))
        for theme in ("AlanOS", "AlanOSLight"):
            places = icons / theme / "places/scalable"
            for name in ("start-here", "start-here-kde", "start-here-kde-plasma", "distributor-logo"):
                self.assertEqual((places / f"{name}.svg").read_text(), LOGO, f"{theme} {name}")
            self.assertIn("<svg", (places / "start-here-symbolic.svg").read_text())
        # icons mode leaves the installed menu, splash and icon themes alone
        self.assertFalse(self.data.exists())

    def test_icons_mode_skips_themes_that_were_not_built(self):
        icons = self.tmp / "build/icons"
        (icons / "AlanOS/places/scalable").mkdir(parents=True)
        self.run_logo("--icons", str(icons))
        self.assertTrue((icons / "AlanOS/places/scalable/start-here.svg").is_file())
        self.assertFalse((icons / "AlanOSLight").exists())


if __name__ == "__main__":
    unittest.main()
