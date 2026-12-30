# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.
"""Resolve the OpenWrt One package selections using an offline ARM apk guest."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile

if not __debug__:
    raise SystemExit("Run with assertions enabled")
sys.dont_write_bytecode = True
os.chdir(Path(__file__).resolve().parents[1])
lab = Path("../OpenWrt-ISP")
build = Path("build")
build.mkdir(exist_ok=True)
indexes = []
for lock in ("lab", "feeds"):
    for row in Path("tests/" + lock + ".lock").read_text().splitlines():
        expected, path, *_ = row.split()
        asset = lab / path
        if lock == "lab" and not path.endswith(("mkvm.py", "kernel.bin", "rootfs.tar.gz", "qemu-system-aarch64.exe")):
            continue
        assert hashlib.sha256(asset.read_bytes()).hexdigest() == expected, path
        if asset.suffix == ".adb":
            indexes.append(asset)
assert len(indexes) == 6
profile = json.loads((lab / "inputs/profiles.json").read_bytes())
assert profile["version_number"] == "25.12.7"
base = profile["default_packages"] + profile["profiles"]["openwrt_one"]["device_packages"]
base += ["luci", "luci-app-attendedsysupgrade"]
assert {"ppp", "firewall4", "nftables", "kmod-usb3"} <= set(base)

def parents(name):
    names = Path("firmware", name + ".txt").read_text().split()
    assert names and len(names) == len(set(names))
    assert all(re.fullmatch(r"[a-z0-9][a-z0-9+_.-]*", n) for n in names)
    return names

minimum = parents("minimal")
recommended = parents("recommended")
extras = parents("lab-extras")
assert set(minimum) <= set(recommended)
assert not set(recommended).intersection(extras)
variants = {"minimal": minimum, "recommended": recommended, "extended": recommended + extras}
for driver in ("ftdi", "pl2303", "cp210x", "ch341"):
    variants[driver] = [item.replace("serial-keyspan", "serial-" + driver) for item in minimum]

init = """#!/bin/sh
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
[ "$$" = 1 ] && [ -f /kb-solver ] || exit 77
set -e
mount -t proc proc /proc
mount -t sysfs sysfs /sys
echo aarch64_cortex-a53 >>/etc/apk/arch
ls /repo/*/packages.adb >/tmp/feeds
mkdir -p /tmp/one/etc/apk/keys
cp /etc/apk/keys/* /tmp/one/etc/apk/keys/
cp -r /repo /tmp/one/repo
solve() {
    apk --no-network --no-progress --root /tmp/one --arch aarch64_cortex-a53 "$@"
}
solve --initdb --no-scripts add
cp /tmp/feeds /tmp/one/etc/apk/repositories
"""
for name, additions in variants.items():
    init += "echo STAGE " + name + "\nsolve --simulate add " + " ".join(base + additions) + "\necho DONE\n"
init += "poweroff -f\n"
sys.path.insert(0, str((lab / "build").resolve()))
import mkvm as vm
with tarfile.open(lab / "build/openwrt-25.12.7-armsr-armv8-rootfs.tar.gz") as rootfs:
    vm.tfread(rootfs)
for adb in indexes:
    vm.add("repo/" + adb.stem + "/packages.adb", adb.read_bytes(), 0o100644)
vm.add("dev/ttyAMA0", b"", 0o20600, 204, 64)
vm.add("dev/urandom", b"", 0o20666, 1, 9)
vm.add("kb-solver", init.encode())
vm.out(build / "solver.cpio")
qemu = lab / "build/qemu"
log = build / "solver.log"
subprocess.run([str(qemu / "qemu-system-aarch64.exe"), "-L", str(qemu / "share"),
                "-nodefaults", "-display", "none", "-nic", "none", "-no-reboot",
                "-machine", "virt", "-cpu", "cortex-a53", "-m", "512",
                "-kernel", str(lab / "build/openwrt-25.12.7-armsr-armv8-generic-kernel.bin"),
                "-initrd", "build/solver.cpio", "-append", "console=ttyAMA0 quiet panic=1 rdinit=/kb-solver",
                "-serial", "file:" + str(log)], timeout=180, check=True)
text = log.read_text(errors="replace")
assert "ERROR:" not in text and text.count("DONE") == len(variants), text[-1400:]
report = ["OpenWrt One 25.12.7 | mediatek/filogic | aarch64_cortex-a53",
          "Offline apk --simulate add, empty root, cached indexes in tests/feeds.lock",
          "No firmware built. Package sizes are not image sizes.", "Base: " + " ".join(base)]
for name, additions in variants.items():
    section = text.split("STAGE " + name + "\n")[1].split("DONE")[0]
    installed = re.findall(r"Installing ([^ ]+) \(", section)
    required = set(additions) | {"ppp", "firewall4", "kmod-usb-serial"}
    if name in ("recommended", "extended"):
        required.update(["sqm-scripts", "kmod-sched-cake", "tc-full", "luci"])
    assert required <= set(installed), (name, required - set(installed))
    result = next(line for line in section.splitlines() if line.startswith("OK:"))
    report.extend(["", name + " " + result, "Added: " + " ".join(additions),
                   "Resolved: " + " ".join(sorted(installed))])
    print(name, result)
Path("results").mkdir(exist_ok=True)
Path("results/firmware.txt").write_text("\n".join(report) + "\n", newline="\n")
