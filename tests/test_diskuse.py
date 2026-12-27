#!/usr/bin/env python3
"""Checks for the Storage card's measuring script. Run: python3 tests/test_diskuse.py"""
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest

SCRIPT = os.path.join(os.path.dirname(__file__), "..", "widgets/org.alanos.sysdisplay/contents/code/diskuse.py")
spec = importlib.util.spec_from_file_location("diskuse", SCRIPT)
sys.dont_write_bytecode = True
diskuse = importlib.util.module_from_spec(spec)
spec.loader.exec_module(diskuse)

BTRFS = """\
30 1 0:27 /@ / rw - btrfs /dev/nvme0n1p2 rw
31 30 0:28 /@home /home rw - btrfs /dev/nvme0n1p2 rw
32 30 0:29 /@log /var/log rw - btrfs /dev/nvme0n1p2 rw
33 30 8:1 / /mnt/ssd2 rw - ext4 /dev/sda1 rw
34 30 0:28 /@home/alan/x /srv/bind rw - btrfs /dev/nvme0n1p2 rw
35 30 0:28 /@home /mnt/again rw - btrfs /dev/nvme0n1p2 rw
36 30 0:30 / /tmp rw - tmpfs tmpfs rw
37 33 8:1 /games /mnt/ssd2/bound rw - ext4 /dev/sda1 rw
38 30 8:2 / /mnt/my\\040disk rw - ext4 /dev/sdb1 rw
"""


class DiskUse(unittest.TestCase):
    def test_subvolumes_once_without_binds_or_other_drives(self):
        self.assertEqual(diskuse.volumes("/", BTRFS), ["/", "/home", "/var/log"])

    def test_a_bind_mount_inside_a_plain_drive_is_not_counted_twice(self):
        self.assertEqual(diskuse.volumes("/mnt/ssd2", BTRFS), ["/mnt/ssd2"])

    def test_spaces_and_unknown_mounts(self):
        self.assertEqual(diskuse.volumes("/mnt/my disk", BTRFS), ["/mnt/my disk"])
        self.assertEqual(diskuse.volumes("/nowhere", BTRFS), ["/nowhere"])

    def test_volumes_add_into_the_folders_above(self):
        got = diskuse.add_up("/", {"/": 10, "/var": 4, "/home": 100, "/home/a": 90, "/var/log": 3}, ["/", "/home", "/var/log"])
        self.assertEqual(got, {"/": 113, "/var": 7, "/home": 100, "/home/a": 90, "/var/log": 3})

    def test_scan_then_show(self):
        with tempfile.TemporaryDirectory(dir=os.path.dirname(os.path.abspath(__file__))) as d:
            env = dict(os.environ, XDG_CACHE_HOME=os.path.join(d, "cache"))
            tree = os.path.join(d, "a tree")
            os.makedirs(os.path.join(tree, "it's \"big\"\n"))
            run = lambda mode: json.loads(subprocess.run([sys.executable, "-I", SCRIPT, mode, tree], env=env, capture_output=True, check=True).stdout)
            self.assertEqual(run("show"), {})
            # tests must not write hundreds of MB: reserve the space without filling it
            with open(os.path.join(tree, "it's \"big\"\n", "f"), "wb") as f:
                st = os.statvfs(tree)
                size = max(50_000_000, (st.f_blocks - st.f_bfree) * st.f_frsize // 2000)
                if size > 4_000_000_000 or st.f_bavail * st.f_frsize < 3 * size:
                    self.skipTest("not enough room")
                os.posix_fallocate(f.fileno(), 0, size + size // 100)
            got = run("scan")
            self.assertEqual([p for p, _ in got["folders"]][:1], [tree])
            self.assertIn(os.path.join(tree, "it's \"big\"\n"), [p for p, _ in got["folders"]])
            self.assertEqual(run("show"), got)


if __name__ == "__main__":
    unittest.main()
