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
echo $$ >/tmp/gw.pid
ip link set lo up
until ip link show uplink >/dev/null 2>&1; do sleep 1; done
ip addr add 192.168.50.254/25 dev uplink
ip addr add 198.51.100.25/32 dev lo
ip link set uplink up
dnsmasq -C /dev/null --no-hosts --no-resolv --bind-interfaces --interface=uplink --address=/web.kilobaud.test/198.51.100.25 --pid-file=/tmp/mockdns.pid
dd if=/dev/urandom of=/tmp/sample bs=1024 count=8 2>/dev/null
socat TCP4-LISTEN:8123,reuseaddr,fork OPEN:/tmp/sample,rdonly &
touch /tmp/gw-ok
while sleep 1; do
    if test -f /tmp/request; then
        rm /tmp/request
        # Flush before either side sends packets. Flushing during a pending
        # proxy ARP lookup can discard the gateway's first queued reply.
        ip neigh flush dev uplink
        touch /tmp/ready
        ping -c 1 -W 4 192.168.50.201
        socat -T 4 TCP4:192.168.50.201:8124,connect-timeout=5 - </dev/null | grep RETRO-SERVICE
        ip neigh show dev uplink
        touch /tmp/in-ok
    fi
done
