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
cd /kit
gen=$(cat /generation)
echo "BOOT $gen $(cat /proc/sys/kernel/random/boot_id)"
trap 'echo "LAB FAIL"; for f in gateway client traffic; do tail -15 /tmp/$f.log 2>/dev/null || :; done; logread | tail -20; ip -4 addr; exit 1' EXIT
mkdir -p /tmp/sysinfo
echo kilobaud,offline-vm >/tmp/sysinfo/board_name
ip link add lab0 type veth peer name uplink
/kbns --net /gateway >/tmp/gateway.log 2>&1 &
for i in $(seq 1 10); do [ -s /tmp/gw.pid ] && break; sleep 1; done
ip link set uplink netns "$(cat /tmp/gw.pid)"
for i in $(seq 1 20); do
    if test -f /tmp/gw-ok && ip -4 addr show lab0 | grep -q '192.168.50.130/'; then break; fi
    sleep 1
done
ip -4 route
test -f /tmp/gw-ok
net=/etc/config/network
fw=/etc/config/firewall
reject() { if sh install.sh "$@"; then echo "unexpected acceptance $*"; exit 7; fi; }
if [ "$gen" = 1 ]; then
    cp "$net" /etc/test-net
    cp "$fw" /etc/test-fw
    mkdir -p /etc/ppp
    echo '# unrelated PAP file' >/etc/ppp/pap-secrets
    reject install existing /dev/ttyS0
    sh install.sh check existing
    test ! -e /etc/config/tcpser
    sh install.sh install existing
    sh install.sh check
    chmod -x /etc/tcpser/run
    reject check
    chmod 755 /etc/tcpser/run
    tcpser -V
    reject install
    if /etc/init.d/tcpser enabled; then exit 2; fi
    echo 'INSTALL PASS'
    reject proxyarp plan bogus 192.168.50.201
    reject proxyarp plan backhaul 192.168.50.40
    reject proxyarp plan backhaul 192.168.50.128
    reject proxyarp plan backhaul 192.168.50.254
    reject proxyarp plan backhaul 192.168.50.130
    reject proxyarp plan backhaul 192.168.50.201 127.0.0.1
    reject proxyarp apply backhaul 192.168.50.201
    mkdir /tmp/deny-nft
    printf '#!/bin/sh\nexit 1\n' >/tmp/deny-nft/nft
    chmod 755 /tmp/deny-nft/nft
    PATH="/tmp/deny-nft:$PATH" reject proxyarp plan backhaul 192.168.50.201
    sh install.sh proxyarp plan backhaul 192.168.50.201 198.51.100.25 >/tmp/override
    grep -Fx 'ms-dns 198.51.100.25' /tmp/override
    sh install.sh proxyarp plan backhaul 192.168.50.201
    cmp "$fw" /etc/test-fw
    echo 'GUARDS PASS'
    KILOBAUD_RESERVED=192.168.50.201 sh install.sh proxyarp apply backhaul 192.168.50.201
    /etc/init.d/tcpser enable
    # Stock sysupgrade declines -b under initramfs. Exercise its real keep list.
    sysupgrade -l >/tmp/keep
    tar -czf /tmp/backup.tgz -C / -T /tmp/keep
    tar -tzf /tmp/backup.tgz >/tmp/list
    for f in etc/tcpser/recovery/tcpser-1.1.6_beta1-r7.apk etc/config/tcpser etc/tcpser/modem.conf etc/tcpser/proxy/firewall etc/ppp/peers/kilobaud etc/init.d/tcpser; do
        grep -Fx "$f" /tmp/list
    done
    echo 'BACKUP PASS'
    sh /fixture
    /etc/init.d/tcpser start
fi
/etc/init.d/tcpser enabled
for i in $(seq 1 10); do pidof tcpser >/dev/null && break; sleep 1; done
pidof tcpser
ubus call service list '{"name":"tcpser"}'
if [ "$gen" = 2 ]; then echo 'AUTOSTART PASS'; fi
test ! -e /sys/class/net/kb-dial0
for call in 1 2; do
    echo "CALL $gen $call"
    rm -f /tmp/client.pid /tmp/in-ok /tmp/out-ok /tmp/received /tmp/request /tmp/ready
    socat 'EXEC:/caller 57600' 'EXEC:/kbns --net /client,pty,rawer,echo=0' >/tmp/client.log 2>&1 &
    for i in $(seq 1 32); do
        if test -e /tmp/in-ok && test -e /tmp/out-ok; then break; fi
        sleep 1
    done
    tr -d '\r' </tmp/client.log | sed '/^$/d'
    cat /tmp/traffic.log
    grep -q '3 packets transmitted, 3 packets received' /tmp/traffic.log
    tail -6 /tmp/gateway.log
    grep -q 'CONNECT 57600' /tmp/client.log
    grep -q 'Starting PPP' /tmp/client.log
    grep -Fq "$(sed -n "${call}p" files/messages)" /tmp/client.log
    grep -q 'PAP authentication succeeded' /tmp/client.log
    test -e /tmp/in-ok
    test -e /tmp/out-ok
    ip -4 addr show kb-dial0 | grep '10.66.7.1 peer 192.168.50.201/32'
    ip -4 route show 192.168.50.201/32 | grep kb-dial0
    grep 192.168.50.201 /proc/net/arp | grep lab0
    echo 'NETWORK PASS'
    kill -HUP "$(cat /tmp/client.pid)"
    for i in $(seq 1 15); do [ -e /sys/class/net/kb-dial0 ] || break; sleep 1; done
    sleep 2
    test ! -e /sys/class/net/kb-dial0
    if grep -q 192.168.50.201 /proc/net/arp || ip -4 route show 192.168.50.201/32 | grep -q kb-dial0; then exit 9; fi
    echo 'CLEAN PASS'
done
cmp /etc/test-net "$net"
grep -Fx '# unrelated PAP file' /etc/ppp/pap-secrets
/etc/init.d/tcpser stop
cp -p /original-run /etc/tcpser/run
cmp files/run /etc/tcpser/run
echo 'PHYSICAL LAUNCHER RESTORED'
if [ "$gen" = 1 ]; then
    test "$(cat /sys/block/vda/size)" = 65536
    tar -cf /tmp/state.tar -C / etc usr/bin/tcpser lib/upgrade/keep.d lib/apk
    test "$(wc -c </tmp/state.tar)" -lt 33553920
    dd if=/tmp/state.tar of=/dev/vda bs=512 seek=1 2>/dev/null
    echo KBISP1 | dd of=/dev/vda bs=512 count=1 2>/dev/null
    sync
    echo REBOOTING
    trap - EXIT
    reboot
    sleep 30
    exit 9
fi
echo 'ROLLBACK CHECK'
cp -p "$fw" /tmp/active
echo '# unrelated edit' >>"$fw"
reject proxyarp remove
grep -F '# unrelated edit' "$fw"
cp -p /tmp/active "$fw"
sh install.sh proxyarp remove
cmp /etc/test-fw "$fw"
cmp files/peer /etc/ppp/peers/kilobaud
reject uninstall
echo '# personalised' >> /etc/tcpser/modem.conf
sysupgrade -l >/tmp/keep
tar -czf /tmp/standalone.tgz -C / -T /tmp/keep
apk --no-network --no-progress del tcpser
test ! -e /usr/bin/tcpser
reject check
tar -xzf /tmp/standalone.tgz -C / etc/tcpser/modem.conf
sh /etc/tcpser/recovery/install.sh restore
sh install.sh check
grep -F '# personalised' /etc/tcpser/modem.conf
tcpser -V
echo 'RECOVERY PASS'
KILOBAUD_REMOVE=yes sh install.sh uninstall
test ! -e /etc/init.d/tcpser
test ! -e /usr/bin/tcpser
test ! -e /etc/config/tcpser
test ! -e /etc/tcpser
test ! -e /etc/ppp/peers/kilobaud
test ! -e /lib/upgrade/keep.d/kilobaud
test ! -L /etc/rc.d/S96tcpser
cmp files/config /etc/kilobaud-saved-*/config/tcpser
cmp files/peer /etc/kilobaud-saved-*/config/kilobaud
grep -Fx '# personalised' /etc/kilobaud-saved-*/tcpser/modem.conf
grep -Fx '# unrelated PAP file' /etc/ppp/pap-secrets
cmp /etc/test-net "$net"
cmp /etc/test-fw "$fw"
echo 'ROLLBACK PASS'
trap - EXIT
