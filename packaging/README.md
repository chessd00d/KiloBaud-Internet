# Building KiloBaud Internet for OpenWrt 25.12.7

One `noarch` APK supplies the dial-up service. Its shell scripts run on OpenWrt and delegate serial I/O to [KiloBaud-Modem v0.2.0](https://github.com/chessd00d/tcpser/releases/tag/v0.2.0), and PPP to OpenWrt's own `pppd`. The modem APK must match the router CPU and ABI. The ISP builder neither downloads nor rebuilds the modem. Check actual board, USB and network support independently. After building, [install the two packages](../QUICKSTART.md#install-two-packages).

## Build on Linux

Use an x86-64 Linux PC with a Linux filesystem. On Ubuntu 24.04 the following packages provide the tools for the build and SDK download.

```sh
sudo apt update
sudo apt install --no-install-recommends make curl ca-certificates zstd
```

For a Git checkout also install `git`. Standard shell tools include `tar`, GNU coreutils, findutils, sed and awk. Select a Linux x86-64 [OpenWrt 25.12.7 SDK](https://downloads.openwrt.org/releases/25.12.7/targets/). This example uses the same SDK as the OpenWrt One modem build. Run the remaining commands as an ordinary user from the source root.

```sh
make help
(
  set -eu
  work=$(mktemp -d "$HOME/openwrt-sdk.XXXXXX")
  file=openwrt-sdk-25.12.7-mediatek-filogic_gcc-14.3.0_musl.Linux-x86_64.tar.zst
  curl -fL --retry 3 -o "$work/$file" \
    "https://downloads.openwrt.org/releases/25.12.7/targets/mediatek/filogic/$file"
  (cd "$work" && printf '%s  %s\n' de190954b4beff475f1b1a4dcd076ad55612a66ab3db4e01abada876ef8348bb "$file" | sha256sum -c -)
  tar --zstd -xf "$work/$file" -C "$work"
  printf 'Extracted SDK is %s\n' "$work/${file%.tar.zst}"
  make openwrt SDK="$work/${file%.tar.zst}"
  (cd dist && sha256sum -c kilobaud-internet-0.2.0-r2.apk.sha256)
)
```

Already have the SDK? Use `make SDK=/absolute/path/to/extracted-sdk`. Plain `make` or `make build` works with an exported `SDK` variable. The builder needs only `Makefile`, `packaging/build.sh`, `packaging/remove.sh`, `service/`, `COPYING`, `NOTICE.md`, `BRANDING.md` and `HARDWARE-FREEDOM.md`. Use a writable temporary directory and leave the host loopback interface up for SDK fakeroot. No external network is required once the SDK is extracted.

The builder packages the scripts and settings using `staging_dir/host/bin/apk mkpkg`. It stages root-owned files with the SDK's fakeroot as an ordinary user. The default `SOURCE_DATE_EPOCH` is `1797811200`. Leave it unchanged to compare builds using identical inputs and SDK. Outputs are `dist/kilobaud-internet-0.2.0-r2.apk` and its adjacent `.apk.sha256`. Local APKs are unsigned. `make clean` removes just these two files.

## Installation boundaries

Use the separate architecture-specific `kilobaud-modem=0.2.0-r2` and stock `ppp` and `socat` dependencies. Add a driver for the actual adapter. The optional Proxy ARP operation also requires a working firewall4 configuration, nftables, an existing forwarded upstream and `ip-full` or `ip-tiny`. Only use dummy credentials on a trusted lab network.

Never force this package over an old ZIP or `tcpser` installation. The r7 and new modem APKs conflict. Migrate the two packages and their settings together after a verified backup. Stop calls before any shutdown, migration or removal. Installation alone starts no service, applies no firewall policy and does not enable Proxy ARP. A configured service needs both `kilobaud-internet.line1.enabled=1` in UCI and `/etc/init.d/kilobaud-internet enable` to start on boot. Start it explicitly after reviewing configuration.

| Path | Purpose |
| --- | --- |
| `/etc/config/kilobaud-internet` | UCI `line1` with device, fixed 57600 bit/s, banner, busy responses and opt-in |
| `/etc/init.d/kilobaud-internet` | procd launch and supervision of modem and PPP listener |
| `/usr/libexec/kilobaud-internet/run` and `banner` | Foreground commands and PPP welcome hook |
| `/etc/kilobaud-internet/messages` and `busy-numbers` | Rotating banner text and simulated engaged numbers |
| `/etc/kilobaud-internet/dialup.pap` | Dedicated permissive simulator PAP policy |
| `/etc/ppp/peers/kilobaud` | Standalone PPP profile for `kb-dial0` |
| `/usr/sbin/kilobaud-proxyarp` | Explicit `plan`, `apply` and `remove` operations |
| `/etc/kilobaud-internet/proxy/` | Saved configuration and integrity manifests for an applied profile |
| `/lib/upgrade/keep.d/kilobaud` | Standard OpenWrt backup selections |
| `/etc/kilobaud-modem/modem.conf` and `profile-0.bin` | Separate modem settings and optional saved slots |

Back up the actual modem profile path if it differs from the default. Keep both matching APKs separately from LuCI or sysupgrade backups, which handle configuration. Record the init enablement separately. If removing a deployment with Proxy ARP active, first stop the service and review the profile with the administrator. Use the supplied removal helper while still installed if the saved and current settings match. Removing the ISP APK does not revert firewall policy.

KiloBaud Internet is GPL-3.0-only. See [COPYING](../COPYING) and [NOTICE.md](../NOTICE.md). KiloBaud-Modem is a separate GPL-2.0-or-later project.
