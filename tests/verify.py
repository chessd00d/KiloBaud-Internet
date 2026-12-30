# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.
"""Cross-check the local distribution against the guest's tested file manifest."""
from pathlib import Path
import hashlib
import os
import posixpath
import re
import sys
import zipfile

if not __debug__:
    raise SystemExit("Run with assertions enabled")
root = Path(__file__).resolve().parents[1]
os.chdir(root)
sys.path.insert(0, str(root))
import kit

def digest(data):
    return hashlib.sha256(data).hexdigest()

def manifest(text):
    return {name: h for h, name in (row.split("  ",1) for row in text.splitlines())}

archive = Path("dist") / kit.ARCHIVE
assert archive.with_suffix(".zip.sha256").read_text().strip() == digest(archive.read_bytes())+"  "+archive.name
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    assert all(name.startswith("KiloBaud-Internet/") for name in z.namelist())
    data = {name.split("/",1)[1]: z.read(name) for name in z.namelist()}
    assert len(data)==len(z.namelist())
assert digest(data["source/"+kit.RELEASE]) == kit.SHA
# Check the ISP notices independently of the builder's allow-list.
assert {"COPYING", "NOTICE.md", "BRANDING.md", "HARDWARE-FREEDOM.md"} <= data.keys()
assert digest(data["COPYING"]) == "8ceb4b9ee5adedde47b31e975c1d90c73ad27b6b165a1dcd80c7c545eb65b903"
assert b"GPL-3.0-only" in data["README.md"]
for guide in ("README.md", "QUICKSTART.md"):
    assert kit.ARCHIVE.encode() in data[guide], guide
    assert b"KiloBaud-Internet-OpenWrt-One-25.12.7-gpl3.zip" not in data[guide], guide
assert b"Developed by chessd00d and the KiloBaud Internet contributors." in data["NOTICE.md"]
assert b"GPL-2.0-or-later" in data["NOTICE.md"]
for name in ("install.sh", "kit.py", "files/banner", "files/init", "files/proxyarp", "files/run"):
    assert b"# SPDX-License-Identifier: GPL-3.0-only" in data[name].splitlines()[:2], name
    assert b"Copyright (C) 2026 chessd00d and contributors" in data[name], name
payload = manifest(data["SHA256SUMS"].decode())
tested = manifest(Path("results/tested.sha256").read_text())
expected = {*kit.GUIDES, "source/"+kit.RELEASE, "SHA256SUMS"}
assert set(payload) == {"install.sh", kit.APK, *("files/"+f for f in kit.FILES)}
assert set(data)==expected.union(payload)
for name, h in payload.items():
    assert digest(data[name]) == h == tested[name], name
for name, h in tested.items():
    if name != kit.APK:
        assert digest(Path(name).read_bytes()) == h,name
for name in kit.GUIDES:
    assert data[name]==Path(name).read_bytes(),name
    if not name.endswith(".md"):
        continue
    for url in re.findall(r"\]\(([^)]+)\)",data[name].decode()):
        if "://" not in url:
            assert posixpath.normpath(posixpath.join(posixpath.dirname(name),url)) in data,url
log = Path("results/boot.log").read_text()
resolution = Path("results/firmware.txt").read_text()
for group in ("minimal", "recommended", "extended", "ftdi", "pl2303", "cp210x", "ch341"):
    assert "\n" + group + " OK:" in resolution, group
for name in ("minimal", "recommended", "lab-extras"):
    packages = data["firmware/"+name+".txt"].decode().split()
    assert " ".join(packages)+"\n" in resolution, name
for phrase in ("missing or non-executable: /etc/tcpser/run", "cannot inspect active fw4 rules",
               "modem package missing", "AUTOSTART PASS", "RECOVERY PASS", "ROLLBACK PASS"):
    assert phrase in log, phrase
for phrase in ("PAP authentication succeeded","CONNECT 57600","OFF-SUBNET 8192 BYTES MATCH",
               "3 packets transmitted, 3 packets received","RETRO-SERVICE","MANAGEMENT BLOCKED",
               "NETWORK PASS","CLEAN PASS"):
    assert log.count(phrase)==4,phrase
print("Kit verified:",len(data),"members,",len(payload),"tested payload hashes")
print("Four authenticated calls, 12/12 gateway pings and four matching transfers")
print("ZIP SHA-256", digest(archive.read_bytes()))
