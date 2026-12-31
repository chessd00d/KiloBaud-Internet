# SPDX-License-Identifier: GPL-3.0-only
#
# KiloBaud Internet
# Copyright (C) 2026 chessd00d and contributors
# https://github.com/chessd00d/KiloBaud-Internet
#
# Developed by chessd00d and the KiloBaud Internet contributors.
# See NOTICE.md for attribution requirements under GPLv3 section 7(b).
# No trade mark rights are granted in the project name or logo.

SDK ?=
APK := dist/kilobaud-internet-0.2.0-r2.apk

.PHONY: all build openwrt clean help
all build: openwrt

openwrt:
	@test -n "$(SDK)" || { echo 'Usage: make openwrt SDK=/path/to/extracted-sdk' >&2; exit 2; }
	sh packaging/build.sh "$(SDK)"

clean:
	$(RM) "$(APK)" "$(APK).sha256"

help:
	@printf '%s\n' \
	    'KiloBaud Internet | OpenWrt 25.12.7' \
	    '  make openwrt SDK=/path/to/extracted-sdk' \
	    '  make SDK=/path/to/extracted-sdk    Same as make build or make openwrt' \
	    '  make clean                         Remove the ISP APK and its checksum' \
	    '  make help                          Show this help' \
	    'The build creates $(APK) and its SHA-256 file.' \
	    'See packaging/README.md for prerequisites and the separate modem package.'
