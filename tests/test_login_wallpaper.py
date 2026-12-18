"""Tests for setup/login/alanos-login-wallpaper, the root helper that copies a span tile
to the login screen. Run: python3 -I -m unittest discover -s tests -v
"""
import importlib.machinery
import importlib.util
import os
import shutil
import stat
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HELPER = ROOT / "setup" / "login" / "alanos-login-wallpaper"
PNG = b"\x89PNG\r\n\x1a\n" + b"\0" * 64
JPEG = b"\xff\xd8\xff\xe0" + b"\0" * 64


def load():
    loader = importlib.machinery.SourceFileLoader("alanos_login_wallpaper", str(HELPER))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class HelperTests(unittest.TestCase):
    def setUp(self):
        self.mod = load()
        self.tmp = Path(tempfile.mkdtemp())
        self.home = self.tmp / "home"
        self.spans = self.home / "Pictures" / "Wallpapers" / "spans" / "set"
        self.spans.mkdir(parents=True)
        self.dest = self.tmp / "dest"

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_accepts_png_in_spans(self):
        p = self.spans / "middle.png"
        p.write_bytes(PNG)
        self.assertEqual(self.mod.validate(p, self.home), p.resolve())

    def test_accepts_jpeg_in_spans(self):
        p = self.spans / "middle.jpg"
        p.write_bytes(JPEG)
        self.assertEqual(self.mod.validate(p, self.home), p.resolve())

    def test_rejects_symlink_escape(self):
        secret = self.tmp / "secret.png"
        secret.write_bytes(PNG)
        link = self.spans / "middle.png"
        link.symlink_to(secret)
        with self.assertRaises(ValueError):
            self.mod.validate(link, self.home)

    def test_rejects_dotdot(self):
        (self.home / "Pictures" / "Wallpapers" / "secret.png").write_bytes(PNG)
        with self.assertRaises(ValueError):
            self.mod.validate(self.spans / ".." / ".." / "secret.png", self.home)

    def test_rejects_non_image(self):
        p = self.spans / "middle.png"
        p.write_text("not an image")
        with self.assertRaises(ValueError):
            self.mod.validate(p, self.home)

    def test_rejects_directory(self):
        with self.assertRaises(ValueError):
            self.mod.validate(self.spans, self.home)

    def test_install_replaces_atomically(self):
        p = self.spans / "middle.jpg"
        p.write_bytes(JPEG)
        self.dest.mkdir()
        (self.dest / "alanos-login.png").write_bytes(PNG)  # an older wallpaper of another type
        out = self.mod.install(p, self.dest)
        self.assertEqual(out, self.dest / "alanos-login.jpg")
        self.assertEqual(out.read_bytes(), JPEG)
        self.assertEqual(stat.S_IMODE(out.stat().st_mode), 0o644)
        self.assertEqual(sorted(x.name for x in self.dest.iterdir()), ["alanos-login.jpg"])

    def test_set_config_points_greeter_at_file(self):
        conf = self.tmp / "plasmalogin.conf"
        conf.write_text("[General]\nKeep=1\n")
        self.mod.set_config(Path("/var/lib/plasmalogin/alanos/alanos-login.jpg"), conf)
        text = conf.read_text()
        self.assertIn("Keep=1", text)
        self.assertRegex(text, r"\[Greeter\]\nWallpaperPluginId=org.kde.image")
        self.assertIn("[Greeter][Wallpaper][org.kde.image][General]\nImage=file:///var/lib/plasmalogin/alanos/alanos-login.jpg", text)

    def test_set_config_leaves_conf_readable_by_greeter(self):
        # The greeter runs as the plasmalogin user; kwriteconfig6 creates a new file as 0600.
        conf = self.tmp / "plasmalogin.conf"
        self.mod.set_config(Path("/x/alanos-login.png"), conf)
        self.assertEqual(stat.S_IMODE(conf.stat().st_mode), 0o644)

    def test_reset_config_removes_keys(self):
        conf = self.tmp / "plasmalogin.conf"
        self.mod.set_config(Path("/x/alanos-login.png"), conf)
        self.mod.reset_config(conf)
        self.assertNotIn("alanos-login", conf.read_text())
        self.assertNotIn("WallpaperPluginId", conf.read_text())

    def test_main_refuses_with_exit_2(self):
        p = self.spans / "middle.png"
        p.write_text("text")
        rc = self.mod.main([str(p)], home=self.home, dest=self.dest)
        self.assertEqual(rc, 2)
        self.assertFalse(self.dest.exists() and any(self.dest.iterdir()))


if __name__ == "__main__":
    unittest.main()
