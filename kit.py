# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.
"""Assemble only reviewed kit files and the frozen upstream distribution, offline."""
from pathlib import Path
from hashlib import sha256
import zipfile, sys

ROOT = Path(__file__).resolve().parent
RELEASE = "KiloBaud-Modem-v0.1.0-r7.zip"
SHA = "fb7361616a65acf432be28ae5030c1cfd5d7b9f905258354a8a080a420461656"
APK = "tcpser-1.1.6_beta1-r7.apk"
FILES = "banner busy-numbers config firewall init keep messages peer proxyarp run".split()
VERSION = "0.1.1"
ARCHIVE = f"KiloBaud-Internet-v{VERSION}-OpenWrt-One-25.12.7.zip"
GUIDES = ("README.md", "QUICKSTART.md", "COPYING", "NOTICE.md",
          "BRANDING.md", "HARDWARE-FREEDOM.md", "kit.py", "docs/PLAN.md", "docs/VM.md",
          "docs/NETWORK.md", "docs/RECOVERY.md", "docs/FIRMWARE.md",
          "firmware/minimal.txt", "firmware/recommended.txt", "firmware/lab-extras.txt")

def kit(archive):
    if sha256(archive.read_bytes()).hexdigest() != SHA:
        raise ValueError("expected the original KiloBaud-Modem v0.1.0 release ZIP")
    with zipfile.ZipFile(archive) as z:
        data = {APK: z.read("KiloBaud-Modem/" + APK)}
    for p in ["install.sh"] + ["files/" + f for f in FILES]:
        data[p] = (ROOT / p).read_bytes()
        if b"\r" in data[p]:
            raise ValueError("Unix line endings required: " + p)
    data["SHA256SUMS"] = "".join(sha256(v).hexdigest()+"  "+k+"\n"
                                for k,v in sorted(data.items())).encode()
    return data

if __name__ == "__main__":
    src = Path(sys.argv[1]) if len(sys.argv)>1 else ROOT.parent / "KiloBaud-Publication/dist" / RELEASE
    data = kit(src)
    data["source/"+RELEASE] = src.read_bytes()
    for p in GUIDES:
        data[p] = (ROOT / p).read_bytes()
    out = ROOT/"dist"/ARCHIVE
    out.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(out,"w") as z:
        for name,body in sorted(data.items()):
            entry=zipfile.ZipInfo("KiloBaud-Internet/"+name, (2026,12,30,0,0,0))
            entry.create_system=3
            entry.external_attr=0o100644 << 16
            z.writestr(entry,body,compress_type=zipfile.ZIP_DEFLATED)
    digest=sha256(out.read_bytes()).hexdigest()
    out.with_suffix(".zip.sha256").write_text(digest+"  "+out.name+"\n",newline="\n")
    print(digest,out.name)
