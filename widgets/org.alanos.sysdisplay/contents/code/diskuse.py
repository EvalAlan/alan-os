#!/usr/bin/env python3
"""Alan-OS System Display: what takes up space on a drive, for the Storage card.
Usage: python3 -I diskuse.py show MOUNT    print the last measurement ({} if there is none)
       python3 -I diskuse.py scan MOUNT    measure now, keep the result, print it
Prints {"mount", "at" (Unix s), "took" (s), "used", "folders": [[path, bytes], ...]}, listing only
folders big enough to matter. It reads sizes and changes nothing; a scan runs at idle priority.
"""
import fcntl
import hashlib
import json
import os
import re
import subprocess
import sys
import time

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "alanos", "diskuse")


def unescape(s):
    return re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), s)


def under(path, top):
    return path != top and path.startswith(top.rstrip("/") + "/")


def volumes(mount, mountinfo):
    """The mounts that make up one drive's tree: MOUNT itself, then other parts of the same
    filesystem mounted below it (btrfs subvolumes such as /home), each part once."""
    rows = []
    for line in mountinfo.splitlines():
        left, _, right = line.partition(" - ")
        f, r = left.split(), right.split()
        if len(f) > 4 and len(r) > 1:
            rows.append((unescape(f[4]), unescape(f[3]), r[1]))     # target, part, device
    here = [r for r in rows if r[0] == mount]
    if not here:
        return [mount]
    _, part, device = here[-1]
    seen, out = {part}, [mount]
    for target, p, dev in sorted(rows):
        if dev != device or not under(target, mount) or p in seen:
            continue
        # a bind mount of a folder that is already counted as part of another volume
        if any(under(p, s) and s != "/" or s == "/" for s in seen):
            continue
        seen.add(p)
        out.append(target)
    return out


def add_up(mount, sizes, vols):
    """du counts each volume on its own: add the ones mounted below into the folders above them."""
    total = dict(sizes)
    for v in vols[1:]:
        size, p = sizes.get(v, 0), v
        while under(p, mount):
            p = os.path.dirname(p)
            total[p] = total.get(p, 0) + size
    return total


def scan(mount):
    st = os.statvfs(mount)
    used = (st.f_blocks - st.f_bfree) * st.f_frsize
    smallest = max(50_000_000, used // 2000)
    with open("/proc/self/mountinfo", encoding="utf-8", errors="surrogateescape") as f:
        vols = volumes(mount, f.read())
    began = time.time()
    # each volume in its own run, so one below the size limit still counts as nothing, not an error
    out = subprocess.run(["ionice", "-c3", "nice", "-n19", "du", "-x", "-0", "-B1", "-t", str(smallest), "--", *vols],
                         stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False).stdout
    sizes = {}
    for item in out.decode("utf-8", "replace").split("\0"):
        size, tab, path = item.partition("\t")
        if tab:
            sizes[path] = int(size)
    folders = sorted(add_up(mount, sizes, vols).items(), key=lambda x: (-x[1], x[0]))
    return {"mount": mount, "at": int(time.time()), "took": round(time.time() - began, 1), "used": used, "folders": folders}


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("show", "scan"):
        sys.exit(__doc__)
    mode, mount = sys.argv[1], os.path.abspath(sys.argv[2])
    kept = os.path.join(CACHE, hashlib.sha256(mount.encode()).hexdigest()[:16] + ".json")
    if mode == "scan":
        os.makedirs(CACHE, mode=0o700, exist_ok=True)
        with open(kept + ".lock", "w") as lock:
            asked = time.time()
            fcntl.flock(lock, fcntl.LOCK_EX)
            # another scan of this drive finished while this one waited: use its result
            if not (os.path.exists(kept) and os.path.getmtime(kept) > asked):
                result = scan(mount)
                with open(kept + ".new", "w", encoding="utf-8") as f:
                    json.dump(result, f)
                os.replace(kept + ".new", kept)
    try:
        with open(kept, encoding="utf-8") as f:
            print(f.read())
    except OSError:
        print("{}")


if __name__ == "__main__":
    main()
