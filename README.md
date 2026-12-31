# KiloBaud Internet

> **AI disclosure** — OpenAI Codex assisted with software engineering, testing and documentation. [Credits and licences](#credits-and-licences)

Turn an OpenWrt router into a one-line dial-up ISP for a retro computer. Plug in a USB to RS-232 adapter, connect a null-modem cable and dial `01865123123`. The computer sees a Hayes-style modem. The call stays inside the simulator and the PPP connection carries real IPv4 traffic. No telephone line is required.

**v0.2.0 · Public Alpha · OpenWrt 25.12.7**

[First call and troubleshooting](QUICKSTART.md) · [Build from source](packaging/README.md) · [AT command chart](https://github.com/chessd00d/tcpser/blob/v0.2.0/docs/AT-chart-r7.md)

```text
AT
OK
ATDT01865123123
CONNECT 57600
KiloBaud Internet | 57600 bps | Hold on to your mouse.
Please don't pick up the phone.
Starting PPP...
```

The greeting rotates. Some diallers hide it. You can edit the messages and make selected numbers return `BUSY`.

## Before you start

* Use a **clean lab router** with OpenWrt 25.12.7, a supported USB to RS-232 adapter and its driver and a separate management connection. The reference hardware is an OpenWrt One with a Keyspan USA-19HS (`kmod-usb-serial-keyspan`). See the [firmware and cable guide](QUICKSTART.md#before-installing).
* Use a full-handshake RS-232 null-modem cable and a computer with a serial terminal or PPP dialler. Set both the modem and the dialler to **57,600 bit/s, 8N1, RTS/CTS**.
* Use dummy PAP credentials on a trusted network. Anyone with access to the serial line can connect. Start with standalone PPP. [Optional Proxy ARP](QUICKSTART.md#optional-proxy-arp) permits bidirectional access through a selected upstream zone.
* **Existing ZIP preview, tcpser r7 or earlier ISP APK?** Stop here. Back up the installation. This alpha provides a fresh installation path. It does not migrate old package ownership, saved profiles or firewall settings. Never force an overwrite.

## Download two packages

On the router, run these commands over SSH. Choose the modem by the exact architecture in `/etc/apk/arch`. Check the release and target too.

```sh
cat /etc/openwrt_release
cat /etc/apk/arch
ls -l /dev/ttyUSB*
```

1. Download the [KiloBaud Internet APK](https://github.com/chessd00d/KiloBaud-Internet/releases/download/v0.2.0/kilobaud-internet-0.2.0-r2.apk) and its [SHA-256 file](https://github.com/chessd00d/KiloBaud-Internet/releases/download/v0.2.0/kilobaud-internet-0.2.0-r2.apk.sha256). All eight modem builds use this one architecture-independent ISP package.
2. Download **one** [KiloBaud-Modem v0.2.0](https://github.com/chessd00d/tcpser/releases/tag/v0.2.0) APK from the table and the modem [SHA256SUMS](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/SHA256SUMS). The ISP requires exactly `kilobaud-modem=0.2.0-r2`.

| APK architecture | OpenWrt target example | Direct modem download |
| --- | --- | --- |
| `aarch64_cortex-a53` | mediatek/filogic (OpenWrt One) | [Download aarch64_cortex-a53 APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-aarch64_cortex-a53.apk) |
| `aarch64_cortex-a72` | bcm27xx/bcm2711 | [Download aarch64_cortex-a72 APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-aarch64_cortex-a72.apk) |
| `aarch64_cortex-a76` | bcm27xx/bcm2712 | [Download aarch64_cortex-a76 APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-aarch64_cortex-a76.apk) |
| `aarch64_generic` | armsr/armv8 | [Download aarch64_generic APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-aarch64_generic.apk) |
| `arm_cortex-a7_neon-vfpv4` | ipq40xx/generic | [Download arm_cortex-a7_neon-vfpv4 APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-arm_cortex-a7_neon-vfpv4.apk) |
| `mips_24kc` | ath79/generic | [Download mips_24kc APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-mips_24kc.apk) |
| `mipsel_24kc` | ramips/mt7621 | [Download mipsel_24kc APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-mipsel_24kc.apk) |
| `x86_64` | x86/64 | [Download x86_64 APK](https://github.com/chessd00d/tcpser/releases/download/v0.2.0/kilobaud-modem-0.2.0-r2-x86_64.apk) |

The examples identify build targets. VM checks covered all eight package combinations. Physical testing covered the OpenWrt One only. If your architecture is missing, stop and check the [modem build guide](https://github.com/chessd00d/tcpser/blob/v0.2.0/packaging/openwrt/README.md).

## Install on the OpenWrt One

Copy the four downloaded files to `/tmp` on the router. The [Quick Start](QUICKSTART.md#install-two-packages) includes a copy example and checks for existing installations. The commands below assume a clean One with its USB serial driver installed and matching OpenWrt package feeds. For another target change the modem filename.

```sh
cd /tmp
isp=kilobaud-internet-0.2.0-r2.apk
modem=kilobaud-modem-0.2.0-r2-aarch64_cortex-a53.apk
sha256sum -c "$isp.sha256"
awk -v name="$modem" '$2 == name' SHA256SUMS | sha256sum -c -
```

**Require an explicit OK for both filenames.** These local APKs are unsigned. Use the trust exception only for verified files. Check the proposed installation first. APK can fetch `ppp`, `socat` and any missing libraries from the matching feeds.

```sh
apk update
apk --allow-untrusted --simulate add "./$modem" "./$isp"
```

Stop on conflicts, removals or architecture warnings. If the plan is correct, install both packages together. Check the tty name before enabling the line.

```sh
apk --allow-untrusted add "./$modem" "./$isp"
kilobaud-modem -V
ls -l /dev/ttyUSB*
```

For an adapter at `/dev/ttyUSB0`, enable the line and automatic startup.

```sh
uci set kilobaud-internet.line1.device='/dev/ttyUSB0'
uci set kilobaud-internet.line1.enabled='1'
uci commit kilobaud-internet
/etc/init.d/kilobaud-internet enable
/etc/init.d/kilobaud-internet start
ubus call service list '{"name":"kilobaud-internet"}'
```

Try `AT` and `ATI` in a serial terminal. Expect `OK` and the modem identity. Close the terminal before using your dialler. Choose PAP, automatic IPv4 and any made-up username and password. Dial the example number **only through the simulator**.

The router's PPP peer is `10.66.7.1` and the standalone caller gets `10.66.7.10`. Check `ip -4 addr show dev kb-dial0` during the call. The interface disappears on hangup. If Windows reports no Internet access, check PPP first. Standalone mode leaves upstream forwarding and DNS unconfigured.

## How it works

```text
Retro PC ─── null-modem cable ─── USB serial adapter on OpenWrt
                                           │
                                  KiloBaud-Modem
                                           │ loopback TCP
                                     socat and PTY
                                           │
                                      stock pppd
                                           │
                                       kb-dial0
                                           │ optional Proxy ARP
                                    trusted upstream
```

OpenWrt's procd supervises the modem and listener. KiloBaud-Modem owns the serial port throughout the call. The ISP uses the new `kilobaud-modem` command. The modem also provides a `tcpser` compatibility symlink.

| To change | File |
| --- | --- |
| Serial device, activation, greeting and busy switches | `/etc/config/kilobaud-internet` |
| Rotating text and engaged numbers | `/etc/kilobaud-internet/messages` and `busy-numbers` |
| Modem identity and profile location | `/etc/kilobaud-modem/modem.conf` |
| PPP peer and dummy login policy | `/etc/ppp/peers/kilobaud` and `/etc/kilobaud-internet/dialup.pap` |

The line is fixed at 57,600 bit/s for this alpha. See [operations and recovery](QUICKSTART.md#operations-and-recovery) before editing a system with Proxy ARP enabled.

## Build on Ubuntu

Use an x86-64 Linux PC. The Makefile packages the shell scripts and configuration using the OpenWrt SDK. It needs no modem sources or target compiler configuration. To build the modem itself separately, see [KiloBaud-Modem](https://github.com/chessd00d/tcpser/blob/v0.2.0/BUILDING.md).

```sh
sudo apt update
sudo apt install --no-install-recommends git make curl ca-certificates zstd
git clone --branch v0.2.0 --depth 1 https://github.com/chessd00d/KiloBaud-Internet.git
cd KiloBaud-Internet
make help
```

Already have the source? Start in the folder containing `Makefile`. Use the [verified SDK download and extraction commands](packaging/README.md#build-on-linux) or point to an extracted OpenWrt 25.12.7 SDK.

```sh
make openwrt SDK=/absolute/path/to/extracted-sdk
(cd dist && sha256sum -c kilobaud-internet-0.2.0-r2.apk.sha256)
```

The default target, `make SDK=/absolute/path/to/extracted-sdk`, builds the same APK. `make clean` removes the two generated files in `dist/`.

## What was tested

On the OpenWrt One, ISP package revision r1 and KiloBaud-Modem v0.2.0-r2 completed three physical calls with two Keyspans and a Linux caller. Each verified PAP, IPv4 and DNS negotiation, Proxy ARP, bidirectional pings and DTR hangup. This alpha uses ISP revision r2 with an updated notice and package version. The installed service scripts and defaults are identical. The r2 package was tested in VMs. A cold boot, Windows dialling and external Internet access with this exact pair remain unverified on hardware.

## Credits and licences

**KiloBaud Internet — developed by [chessd00d](https://github.com/chessd00d) and the KiloBaud Internet contributors.**

Copyright © 2026 chessd00d and contributors.

KiloBaud Internet uses [GPL-3.0-only](COPYING). See [attribution](NOTICE.md), [branding](BRANDING.md) and [hardware freedom](HARDWARE-FREEDOM.md). The separate [KiloBaud-Modem](https://github.com/chessd00d/tcpser/tree/v0.2.0) builds on [Jim Brain's tcpser](https://github.com/go4retro/tcpser) and retains GPL-2.0-or-later. See the [modem authors and history](https://github.com/chessd00d/tcpser/blob/v0.2.0/README.md#licence-authors-and-history).
