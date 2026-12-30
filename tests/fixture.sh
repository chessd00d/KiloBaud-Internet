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
# Test-only substitution for the physical adapter. Never part of the kit.
set -eu
grep -qw kb_offline=1 /proc/cmdline && test -f /kb-guard || exit 77
cmp /kit/files/run /etc/tcpser/run
cp -p /etc/tcpser/run /original-run
sed -e '/while .* -c .*device/d' -e 's/-d "$device"/-v 127.0.0.1:25232/' /original-run >/virtual-run
grep -q '25232' /virtual-run
chmod 755 /virtual-run
cp /virtual-run /etc/tcpser/run
