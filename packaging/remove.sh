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
# Only unlink the service. Operator-owned credentials and network state stay put.
if [ -z "${IPKG_INSTROOT:-}" ] && [ -x /etc/init.d/kilobaud-internet ]; then
    if /etc/init.d/kilobaud-internet running >/dev/null 2>&1; then /etc/init.d/kilobaud-internet stop; fi
    /etc/init.d/kilobaud-internet disable
fi
exit 0
