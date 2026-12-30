#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.
[ "$$" = 1 ] && [ "$(cat /kb-guard 2>/dev/null)" = isolated-v1 ] || exit 77
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
grep -qw kb_offline=1 /proc/cmdline || exit 77
fail() { echo "LAB FAIL $*"; poweroff -f; sleep 60; }
mkdir -p /tmp/lock /tmp/run
echo aarch64_cortex-a53 >>/etc/apk/arch
apk --no-network --no-progress --repositories-file /repos add socat kmod-veth ip-tiny || fail stock
test "$(cat /sys/block/vda/size)" = 65536 || fail disk
set -- $(tr ':' ' ' </sys/block/vda/dev)
mknod /dev/labdisk b "$1" "$2" || fail mknod
if dd if=/dev/labdisk bs=512 count=1 2>/dev/null | grep -q 'KBISP1'; then
    echo 'RESTORING VM STATE'
    dd if=/dev/labdisk bs=512 skip=1 2>/dev/null | tar -xf - -C / || fail snapshot
    echo 2 >/generation
    sh /fixture || fail fixture
else
    echo 1 >/generation
fi
umount /proc
umount /sys
exec /init
