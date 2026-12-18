"""Tests for src/sysdisplay.py, which writes the system display widget's SysPalette.qml
from palette.env and palette-light.env. Run: python3 -I -m unittest discover -s tests -v
"""
import importlib.util
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("sysdisplay", ROOT / "src" / "sysdisplay.py")
sysdisplay = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sysdisplay)

DARK = {"BAR_COLOR": "#283444", "VIEW_COLOR": "#151c26", "ACCENT_COLOR": "#1fc9b3", "LOCK_TEXT_COLOR": "#f8fafc"}
LIGHT = {"BAR_COLOR": "#e8edf3", "VIEW_COLOR": "#ffffff", "ACCENT_COLOR": "#0f9d8c", "LOCK_TEXT_COLOR": "#f8fafc"}


class PaletteTests(unittest.TestCase):
    def test_parse_env_strips_comments(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "p.env"
            p.write_text("# a palette\nACCENT_COLOR=#1fc9b3   # teal\n\nDOCK_RADIUS=24\n")
            env = sysdisplay.parse_env(p)
        self.assertEqual(env["ACCENT_COLOR"], "#1fc9b3")
        self.assertEqual(env["DOCK_RADIUS"], "24")

    def test_output_is_qml_qtobject(self):
        qml = sysdisplay.render_palette(DARK, LIGHT)
        self.assertTrue(qml.startswith("import QtQuick"))
        self.assertIn("QtObject {", qml)
        self.assertIn("property bool light: false", qml)

    def test_render_uses_both_palettes(self):
        qml = sysdisplay.render_palette(DARK, LIGHT)
        self.assertIn("283444", qml)
        self.assertIn("e8edf3", qml)
        self.assertRegex(qml, r'property color accent: light \? "#0f9d8c" : "#1fc9b3"')

    def test_glass_alpha(self):
        qml = sysdisplay.render_palette(DARK, LIGHT)
        # BAR_COLOR at 60% alpha, VIEW_COLOR at 70% (Qt #AARRGGBB)
        self.assertIn('"#99283444"', qml)
        self.assertIn('"#b3151c26"', qml)

    def test_fixed_status_colours(self):
        qml = sysdisplay.render_palette(DARK, LIGHT)
        self.assertIn('property color warn: "#f5b544"', qml)
        self.assertIn('property color hot: "#f87171"', qml)
        self.assertIn('property color gpu: "#a78bfa"', qml)
        self.assertIn('property color ram: "#60a5fa"', qml)

    def test_cli_writes_file(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "sub" / "SysPalette.qml"
            rc = sysdisplay.main([str(ROOT / "palette.env"), str(ROOT / "palette-light.env"), str(out)])
            self.assertEqual(rc, 0)
            self.assertIn("QtObject {", out.read_text())


class WidgetFileTests(unittest.TestCase):
    # QtQuick's own types win over same-named files in the widget folder, silently.
    QT_TYPES = {"Palette", "Text", "Item", "Rectangle", "Image", "Row", "Column", "Grid", "Loader",
                "Repeater", "Timer", "Canvas", "Shape", "Glow", "Window", "Label", "Gradient", "Behavior"}

    def test_no_file_shadows_a_qtquick_type(self):
        ui = ROOT / "widgets" / "org.alanos.sysdisplay" / "contents" / "ui"
        clashes = sorted(p.stem for p in ui.glob("*.qml") if p.stem in self.QT_TYPES - {"Glow"})
        self.assertEqual(clashes, [])


if __name__ == "__main__":
    unittest.main()
