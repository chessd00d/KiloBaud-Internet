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
set -eu
grep -qw kb_offline=1 /proc/cmdline && test -f /kb-guard || exit 77
ip link set lo up
echo $$ >/tmp/client.pid
(
    for i in $(seq 1 20); do
        if ip -4 addr show retro 2>/dev/null | grep -q 192.168.50.201; then break; fi
        sleep 1
    done
    echo RETRO-SERVICE >/tmp/service
    socat TCP4-LISTEN:8124,reuseaddr,fork OPEN:/tmp/service,rdonly &
    sleep 1
    touch /tmp/request
    until test -f /tmp/ready; do sleep 1; done
    ping -c 1 -W 4 10.66.7.1
    ping -c 3 -W 4 192.168.50.254
    if ping -c 1 -W 1 192.168.50.130; then exit 14; fi
    echo 'MANAGEMENT BLOCKED'
    dns=$(awk '/primary.*DNS address/ {print $NF;exit}' /tmp/client.log)
    test "$dns" = 192.168.50.254
    nslookup web.kilobaud.test "$dns" | grep '198.51.100.25'
    socat -T 10 -u TCP4:198.51.100.25:8123 OPEN:/tmp/received,creat,trunc
    cmp /tmp/sample /tmp/received
    echo 'OFF-SUBNET 8192 BYTES MATCH'
    touch /tmp/out-ok
) >/tmp/traffic.log 2>&1 &
exec pppd local 57600 noauth noipdefault nodetach noipv6 ifname retro defaultroute usepeerdns user demo password dummy logfd 2
