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
grep -qw kb_offline=1 /proc/cmdline && test -f /kb-guard || exit 77
( sleep 2; /exercise; echo "LAB EXIT $?"; poweroff -f ) </dev/null >/dev/console 2>&1 &
exit 0
