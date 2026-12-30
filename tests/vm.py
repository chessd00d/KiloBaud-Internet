# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.
"""Run the isolated OpenWrt installer and reboot test. Windows, Python 3.12."""
from pathlib import Path
import sys, subprocess, hashlib, os, tarfile, re
sys.dont_write_bytecode=True
os.chdir(Path(__file__).resolve().parents[1])
sys.path.insert(0,str(Path.cwd()))
import kit
if not __debug__: raise SystemExit("assertions required")
lab=Path("../OpenWrt-ISP")
build=Path("build")
build.mkdir(exist_ok=True)
for row in Path("tests/lab.lock").read_text().splitlines():
    h,p=row.split()
    assert hashlib.sha256((lab/p).read_bytes()).hexdigest()==h,p
sys.path.insert(0,str((lab/"build").resolve()))
import mkvm as vm
kernel=lab/"build/openwrt-25.12.7-armsr-armv8-generic-kernel.bin"
with tarfile.open(lab/"build/openwrt-25.12.7-armsr-armv8-rootfs.tar.gz") as t:
    vm.tfread(t)
def put(name,path,mode=0o100755):
    vm.add(name,Path(path).read_bytes(),mode)
for row in Path("tests/lab.lock").read_text().splitlines():
    _,p=row.split()
    if p.startswith("build/sqm/repo/"):
        put(p.removeprefix("build/sqm/"),lab/p,0o100644)
vm.add("repos","".join(f"/repo/{i}/packages.adb\n" for i in range(5)).encode(),0o100644)
for name,ma,mi in [('ttyAMA0',204,64),('zero',1,5),('random',1,8),('urandom',1,9),('ppp',108,0)]:
    vm.add('dev/'+name,b'',0o20666,ma,mi)
put('caller',lab/'build/sqm/caller')
put('kbns',lab/'dual-keyspan/kbns-one')
for f in ('prepare','exercise','gateway','client','fixture','local'):
    put('etc/rc.local' if f=='local' else f, 'tests/'+f+'.sh')
for f in ('network','firewall'):
    put('etc/config/'+f,'tests/'+f,0o100644)
data=kit.kit(Path("../KiloBaud-Publication/dist")/kit.RELEASE)
for name,body in data.items():
    vm.add("kit/"+name,body,0o100644)
vm.add("kb-guard",b"isolated-v1\n",0o100600)
vm.add('dev/vda',b'',0o060600,254,0)
vm.out(build/'guest.cpio')
log=build/'boot.log'
disk=build/'guest.disk'
with disk.open('wb') as f:f.truncate(32*1024*1024)
qemu=lab/"build/qemu"
args=[str(qemu/'qemu-system-aarch64.exe'),'-L',str(qemu/'share'),'-nodefaults','-display','none','-nic','none',
      '-machine','virt','-cpu','cortex-a53','-m','768','-kernel',str(kernel),'-initrd','build/guest.cpio',
      '-append','console=ttyAMA0 quiet panic=-1 kb_offline=1 rdinit=/prepare','-serial','file:'+str(log),
      '-drive','file=build/guest.disk,format=raw,if=none,id=state','-device','virtio-blk-device,drive=state']
print("Starting isolated guest",flush=True)
subprocess.run(args,timeout=540,check=True)
text=re.sub(r"\x1b(?:\[[0-9;]*[mK]|[78])","",log.read_text(errors="replace").replace("\r",""))
print(text[-1200:])
assert "LAB EXIT 0" in text and "LAB FAIL" not in text
assert len(set(re.findall(r"^BOOT \d ([0-9a-f-]+)",text,re.M)))==2
for phrase in ("missing or non-executable: /etc/tcpser/run", "cannot inspect active fw4 rules",
               "modem package missing", "Managed installation files verified."):
    assert phrase in text, phrase
for marker,count in {"NETWORK PASS":4,"CLEAN PASS":4,"AUTOSTART PASS":1,
                     "ROLLBACK PASS":1,"BACKUP PASS":1,"INSTALL PASS":1,"GUARDS PASS":1,
                     "RECOVERY PASS":1,"PHYSICAL LAUNCHER RESTORED":2}.items():
    assert text.splitlines().count(marker)==count,marker
Path("results").mkdir(exist_ok=True)
Path("results/boot.log").write_text("\n".join(line.rstrip() for line in text.splitlines()).rstrip()+"\n",encoding="utf-8",newline="\n")
files=[*Path("tests").glob("*"),Path("kit.py")]
Path("results/tested.sha256").write_text(data["SHA256SUMS"].decode()+
    "".join(hashlib.sha256(f.read_bytes()).hexdigest()+"  "+f.as_posix()+"\n"
            for f in sorted(files) if f.is_file()),newline="\n")
print("PASS: two guest boots, four virtual calls")
