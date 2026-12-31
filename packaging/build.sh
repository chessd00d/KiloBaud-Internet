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
die() { echo "kilobaud-internet: $*" >&2; exit 1; }
[ "$#" = 1 ] && [ -n "$1" ] || die "supply one SDK directory"
sdk=$(cd "$1" && pwd -P)
cd "$(dirname "$0")/.."
export STAGING_DIR_HOST="$sdk/staging_dir/host"
apk=$STAGING_DIR_HOST/bin/apk
[ -x "$apk" ] || die "missing SDK apk"
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1797811200}
umask 022

pkg=kilobaud-internet
version=0.2.0-r2
name=$pkg-$version.apk
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
root=$tmp/payload
meta=$root/lib/apk/packages/$pkg
share=$root/usr/share/$pkg
base=$root/etc/$pkg
helpers=$root/usr/libexec/$pkg
mkdir -p "$root/etc/config" "$root/etc/init.d" "$root/etc/ppp/peers" "$base" \
    "$root/lib/upgrade/keep.d" "$root/lib/apk/packages" "$share/files" "$helpers" "$root/usr/sbin"
cp service/config "$root/etc/config/$pkg"
cp service/init "$root/etc/init.d/$pkg"
cp service/run service/banner "$helpers/"
cp service/busy-numbers service/messages service/dialup.pap "$base/"
cp service/peer "$root/etc/ppp/peers/kilobaud"
cp service/peer service/firewall "$share/files/"
cp service/proxyarp "$root/usr/sbin/kilobaud-proxyarp"
cp COPYING NOTICE.md BRANDING.md HARDWARE-FREEDOM.md "$share/"
find "$root" -type f -exec chmod 644 '{}' ';'
for f in "$helpers/run" "$helpers/banner" "$root/etc/init.d/$pkg" "$root/usr/sbin/kilobaud-proxyarp"; do
    sh -n "$f"
    chmod 755 "$f"
done
sh -n packaging/remove.sh
(cd "$root" && find . -type f | sed 's|^\.||' | sort) >"$meta.list"
cat >"$meta.conffiles" <<'EOF'
/etc/config/kilobaud-internet
/etc/ppp/peers/kilobaud
/etc/kilobaud-internet/dialup.pap
/etc/kilobaud-internet/busy-numbers
/etc/kilobaud-internet/messages
EOF
while IFS= read -r path; do
    chmod 600 "$root$path"
    hash=$(sha256sum "$root$path")
    echo "$path ${hash%% *}"
done <"$meta.conffiles" >"$meta.conffiles_static"
cat "$meta.conffiles" >"$root/lib/upgrade/keep.d/kilobaud"
cat >>"$root/lib/upgrade/keep.d/kilobaud" <<'EOF'
/etc/kilobaud-modem/modem.conf
/etc/kilobaud-modem/profile-0.bin
/etc/kilobaud-internet/proxy/
EOF
find "$root" -exec touch -h -d "@$SOURCE_DATE_EPOCH" '{}' ';'
mkdir -p dist
set -- "$apk"
if [ "$(id -u)" != 0 ]; then
    set -- "$STAGING_DIR_HOST/bin/fakeroot" "$apk"
fi
"$@" mkpkg --info "name:$pkg" --info "version:$version" --info arch:noarch \
    --info 'description:KiloBaud Internet serial PPP service for OpenWrt' \
    --info license:GPL-3.0-only --info "origin:$pkg" \
    --info url:https://github.com/chessd00d/KiloBaud-Internet \
    --info 'depends:ppp socat kilobaud-modem=0.2.0-r2' \
    --script pre-deinstall:packaging/remove.sh \
    --files "$root" --output "$tmp/$name"
"$apk" adbdump "$tmp/$name" >"$tmp/metadata"
awk '/^[[:space:]]*(user|group):/ { if ($2 != "root") exit 1; seen++ }
    END { if (!seen) exit 1 }' "$tmp/metadata" || die "expected root-owned files"
mv "$tmp/$name" "dist/$name"
cd dist
sha256sum "$name" >"$name.sha256"
cat "$name.sha256"
