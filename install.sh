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
# KiloBaud Internet, one trusted lab line. No interface or route reconfiguration.
set -eu
umask 077
cd "$(dirname "$0")"
fail() { echo "KiloBaud: $*" >&2; exit 1; }
check() { echo "$1  $2" | sha256sum -c - >/dev/null || fail "digest mismatch: $2"; }
mode=${1:-check}
[ "$(id -u)" = 0 ] || fail 'run as root'
. /etc/openwrt_release
[ "$DISTRIB_RELEASE" = 25.12.7 ] || fail 'requires OpenWrt 25.12.7'
board=$(cat /tmp/sysinfo/board_name)
case "$board:$DISTRIB_TARGET" in
  openwrt,one:mediatek/filogic) grep -qx aarch64_cortex-a53 /etc/apk/arch || fail 'wrong APK architecture' ;;
  kilobaud,offline-vm:armsr/armv8) grep -qw 'kb_offline=1' /proc/cmdline || fail 'unknown VM' ;;
  *) fail 'unsupported board or target' ;;
esac
pkg=tcpser-1.1.6_beta1-r7.apk
apkhash=23bb5418217c7b95cdde54d1afeeb82a8aaacf70dd9baf4b4fad82a973283f7c
binhash=ad76ffebf88c91ef1baadd06ec19349ae7ae11fe4cc2c2072bb12d88d8932d5f
base=/etc/tcpser
peer=/etc/ppp/peers/kilobaud
init=/etc/init.d/tcpser
config=/etc/config/tcpser
keep=/lib/upgrade/keep.d/kilobaud
recovery=$base/recovery
sha256sum -c SHA256SUMS >/dev/null || fail 'incomplete or changed kit'
check "$apkhash" "$pkg"
case "$mode" in
  proxyarp) shift; check "$binhash" /usr/bin/tcpser; exec sh files/proxyarp "$@" ;;
  install|check|restore|uninstall) ;;
  *) fail 'check | install [keyspan|ftdi|pl2303|cp210x|ch341|existing] [/dev/ttyUSBn] | proxyarp plan|apply|remove | restore | uninstall' ;;
esac
[ "$#" -le 3 ] || fail 'too many arguments'
if [ -f "$recovery/driver" ]; then
    driver=$(cat "$recovery/driver")
    device=$(uci -q get tcpser.line1.device)
    [ "$#" -le 1 ] || fail 'edit /etc/config/tcpser on existing installs'
    [ "$(uci -q get tcpser.line1.speed)" = 57600 ] || fail 'MVP requires 57600'
    check "$apkhash" "$recovery/$pkg"
    [ "$mode" != install ] || fail 'already installed, use check or restore'
else
    case "$mode" in restore|uninstall) fail 'no managed installation' ;; esac
    driver=${2:-keyspan}
    device=${3:-/dev/ttyUSB0}
    for f in "$base" "$config" "$init" "$peer" "$keep" /usr/bin/tcpser; do
        [ ! -e "$f" ] && [ ! -L "$f" ] || fail "existing path: $f"
    done
    if apk info -e tcpser >/dev/null 2>&1; then fail 'existing package'; fi
fi
case "$device" in /dev/ttyUSB[0-9]|/dev/ttyUSB[0-9][0-9]) ;; *) fail 'expected /dev/ttyUSB0 through ttyUSB99' ;; esac
case "$driver" in
  keyspan|ftdi|pl2303|cp210x|ch341) module=kmod-usb-serial-$driver ;;
  existing) module='' ;;
  *) fail 'unknown driver' ;;
esac
[ "$board" != kilobaud,offline-vm ] || [ -z "$module" ] || fail 'use existing in the no-USB VM'
if [ "$mode" = uninstall ]; then
    [ ! -e "$base/proxy" ] || fail 'remove proxyarp first'
    [ ! -e /sys/class/net/kb-dial0 ] || fail 'disconnect first'
    check "$binhash" /usr/bin/tcpser
    [ "${KILOBAUD_REMOVE:-}" = yes ] || fail 'back up settings, then set KILOBAUD_REMOVE=yes'
    if "$init" running >/dev/null 2>&1; then "$init" stop; fi
    if "$init" enabled; then "$init" disable; fi
    # Preserve user settings, including any binary profile, outside package ownership.
    saved=/etc/kilobaud-saved-$$
    # The UCI file and the settings directory both have basename tcpser.
    mkdir "$saved"
    mkdir "$saved/config"
    cp -p "$config" "$peer" "$saved/config/"
    cp -Rp "$base" "$saved/"
    echo "Settings and recovery kit: $saved"
    apk --no-network --no-progress del tcpser
    rm -f "$init" "$config" "$peer" "$keep"
    if [ -d "$base" ]; then mv "$base" "$saved/remaining"; fi
    exit 0
fi
missing=''
for dependency in ppp socat $module; do
    if ! apk info -e "$dependency" >/dev/null 2>&1; then missing="$missing $dependency"; fi
done
echo "Target $board, modem r7, $device, 57600 8N1 RTS/CTS. Missing packages:${missing:- none}."
if [ -e /usr/bin/tcpser ]; then check "$binhash" /usr/bin/tcpser; fi
if [ "$mode" = check ]; then
    if [ -f "$recovery/driver" ]; then
        [ -z "$missing" ] || fail 'required packages missing'
        apk info -e tcpser >/dev/null 2>&1 || fail 'modem package missing, see recovery guide'
        for f in /usr/bin/tcpser /usr/sbin/pppd /usr/bin/socat "$init" "$base/run" "$base/banner"; do
            [ -f "$f" ] && [ -x "$f" ] || fail "missing or non-executable: $f"
        done
        for f in "$peer" "$keep" "$base/modem.conf" "$base/dialup.pap" "$base/messages" "$base/busy-numbers" "$recovery/install.sh"; do
            [ -f "$f" ] || fail "missing: $f"
        done
        (cd "$recovery" && sha256sum -c SHA256SUMS >/dev/null) || fail 'damaged recovery kit'
        echo 'Managed installation files verified.'
    fi
    exit 0
fi
[ -z "$(uci changes)" ] || fail 'resolve pending UCI edits'
[ ! -e /sys/class/net/kb-dial0 ] || fail 'disconnect first'
if [ -n "$missing" ]; then
    [ "$board" = openwrt,one ] || fail 'incomplete VM feed'
    apk update
    apk add $missing
fi
if ! apk info -e tcpser >/dev/null 2>&1; then
    # A restored config must survive package installation.
    if [ "$mode" = restore ]; then
        [ ! -e "$base/pre-restore.conf" ] || fail 'review prior restore attempt first'
        cp -p "$base/modem.conf" "$base/pre-restore.conf"
    fi
    apk --no-network --no-progress --allow-untrusted add --force-non-repository "./$pkg"
    if [ "$mode" = restore ]; then mv "$base/pre-restore.conf" "$base/modem.conf"; fi
fi
check "$binhash" /usr/bin/tcpser
if [ "$mode" = install ]; then
    mkdir -p "$recovery" /etc/ppp/peers /lib/upgrade/keep.d
    cp -R files "$pkg" SHA256SUMS install.sh "$recovery/"
    echo "$driver" >"$recovery/driver"
    sed "s|/dev/ttyUSB0|$device|" files/config >"$config"
    cp files/init "$init"
    cp files/peer "$peer"
    cp files/banner files/run files/messages files/busy-numbers "$base/"
    printf '* kilobaud-sim "" 10.66.7.10\n' >"$base/dialup.pap"
    cp files/keep "$keep"
fi
chmod 755 "$init" "$base/run" "$base/banner"
chmod 600 "$config" "$peer" "$base/dialup.pap" "$base/messages" "$base/busy-numbers"
list=$(sysupgrade -l)
for f in "$keep" "$init" "$config" "$peer" "$base/banner" "$base/run" "$base/modem.conf" "$base/dialup.pap" "$recovery/$pkg" "$recovery/install.sh" "$recovery/driver"; do
    printf '%s\n' "$list" | grep -Fxq "$f" || fail "check backup list: $f"
done
echo 'Backup list verified. Service state unchanged. To enable after review:'
echo '/etc/init.d/tcpser enable && /etc/init.d/tcpser start'
