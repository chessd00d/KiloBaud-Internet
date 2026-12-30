# Prepare an OpenWrt One for KiloBaud Internet

Start at the [OpenWrt Firmware Selector](https://firmware-selector.openwrt.org/). Choose **OpenWrt One** and check the latest stable release against the [release index](https://downloads.openwrt.org/releases/). This preview supports **25.12.7 only**. Confirm the model, version and target before requesting an image. The [matching selector entry](https://firmware-selector.openwrt.org/?version=25.12.7&target=mediatek%2Ffilogic&id=openwrt_one) uses `openwrt_one`, target `mediatek/filogic`, package architecture `aarch64_cortex-a53`. The [target downloads](https://downloads.openwrt.org/releases/25.12.7/targets/mediatek/filogic/) include the device profiles and checksums for official stock images.

If a newer stable release appears, the installer will stop. Wait for a kit tested with that release or validate a separate build in a disposable lab first. Do not bypass the version check, downgrade a working router for this preview, or reuse kernel modules from another release.

## What to paste

1. Expand **Customize installed packages and/or first boot script**. Keep the board defaults, including USB host support, `ppp`, `firewall4`, `nftables`, `netifd`, `uci`, `dropbear` and the standard LuCI selection. The resolver test includes `luci` and `luci-app-attendedsysupgrade` with the device defaults. Add them if absent and wanted. If customising a stripped image, restore the board defaults first.
2. Append **one** line below, separated from the existing list by a space. Skip names already present. Each line lists top-level selections. Leave the first-boot script empty. Keep the existing TLS and Wi-Fi providers.
3. Review the final list before requesting a build. Use the result's own checksum, check the image fits, and follow the device's upgrade instructions. On an existing OpenWrt installation use the matching **Sysupgrade** image. Back up off-device first, review the keep-settings choice and have a local recovery path. A settings backup cannot guarantee retention of all packages, addresses or access. Reflashing a working matching installation with these packages already present is unnecessary.

### Recommended for a first installation

[Copy this line](../firmware/recommended.txt) for the Keyspan USA-19HS, with LuCI and tools to diagnose a failed dial or connection. This includes the minimum.

```text
socat kmod-usb-serial-keyspan ip-full luci-ssl luci-mod-dashboard luci-app-statistics tc-full luci-app-sqm nano-full openssh-sftp-server usbutils picocom coreutils-stat coreutils-stty coreutils-timeout ss tcpdump ethtool-full curl bind-dig iputils-tracepath mtr-json iperf3-ssl conntrack strace lsof htop lsblk jq-full diffutils unzip file
```

### Minimum for dial-up with Proxy ARP

[Copy this shorter line](../firmware/minimal.txt) for a Keyspan on a stock image. The serial-only installation can omit `ip-full` if upstream access is unnecessary.

```text
socat kmod-usb-serial-keyspan ip-full
```

| Component | Why it is here |
| --- | --- |
| Stock `ppp` | Supplies pppd for serial PPP. The PPPoE client module alone is insufficient. |
| `socat` | Connects the modem's loopback TCP endpoint to a pseudo-terminal and pppd. |
| `kmod-usb-serial-keyspan` | Pulls in the serial core. Use only the driver for your adapter. |
| `ip-full` | Route lookup and neighbour inspection for Proxy ARP. The lab also tested `ip-tiny`. Install only one provider. |
| KiloBaud-Modem r7 | Bundled separately in the kit as a pinned APK. Leave `tcpser` out of the selector. No compiler or development tools are required on the router. |

The kit can fetch missing `ppp`, `socat` and the requested driver on a supported One with matching feeds. Preinstall them for offline use. It checks the iproute2 package at the Proxy ARP planning stage. The ZIP does not bundle stock OpenWrt dependencies.

## Serial alternatives

Replace just the Keyspan package in the selected line and pass the matching driver to `sh install.sh install DRIVER /dev/ttyUSB0`. Verify the actual device path first. A successful package resolution confirms availability only.

| Installer value | Firmware package | Evidence |
| --- | --- | --- |
| `keyspan` | `kmod-usb-serial-keyspan` | Two USA-19HS adapters on a USB hub passed 20 physical calls on the One. |
| `ftdi` | `kmod-usb-serial-ftdi` | Package resolution only |
| `pl2303` | `kmod-usb-serial-pl2303` | Package resolution only |
| `cp210x` | `kmod-usb-serial-cp210x` | Package resolution only |
| `ch341` | `kmod-usb-serial-ch341` | Package resolution only |
| `existing` | Already provided by operator | Skips the driver request. Still requires a supported ttyUSB path. |

Select a true RS-232 adapter with modem-control signals. An adapter using a supported chipset can still omit RTS/CTS or DTR/DCD wiring. The Windows-side reference is a native COM port. Avoid the Windows Keyspan combination that froze the previous test machine.

## Why the recommended list is longer

The baseline comes from the 24 December 2026 OpenWrt One inventory, including later records of Dashboard, Statistics and SQM. The extra packages absent from that initial inventory are listed below as additional troubleshooting tools. Some utilities can also exist as BusyBox applets. This is a curated list. It excludes unrelated network servers and accounts from the usual installation.

- **LuCI** provides HTTPS administration through `luci-ssl`, a dashboard through `luci-mod-dashboard`, graphs through `luci-app-statistics` and optional queue management through `luci-app-sqm`. The solver pulled in `sqm-scripts` and `kmod-sched-cake`. `tc-full` is selected for complete traffic diagnostics. The installer leaves SQM unconfigured.
- **Routine work** uses `nano-full`, SFTP, `usbutils` for lsusb, `picocom` for an idle serial endpoint, `htop`, `lsblk`, `lsof` and `strace`.
- **Network diagnosis** uses tcpdump, ethtool, curl, dig, tracepath, mtr, iperf3 and conntrack. Avoid recording credentials or private user traffic.
- **Additional troubleshooting tools** include `coreutils-stat` for file ownership, modes and timestamps, `coreutils-stty` for serial settings, `coreutils-timeout` for bounded commands, `ss` for sockets, `jq-full` for JSON, `diffutils`, `file` and `unzip`. LuCI Statistics does not provide the shell command `stat`. Opening the modem tty can disturb the line. Stop the idle service before using stty or a terminal.

### Optional wider lab

Only for operators also recreating the older routing and broadband lab, append [these extras](../firmware/lab-extras.txt) to the recommended set. They add PPPoE server management, RADIUS components, OSPF, WireGuard and VXLAN support, spanning tree and extra admin tools. Review any additional services and storage requirements separately. No account server, SQM policy or routing protocol is required for this MVP.

```text
luci-app-rp-pppoe-server ppp-mod-radius freeradius3-mod-chap freeradius3-mod-files freeradius3-mod-detail frr-ospfd frr-ospf6d luci-proto-wireguard luci-proto-vxlan ustp kmod-netem screen bash btop sudo shadow-useradd shadow-groupadd shadow-usermod wget-ssl
```

## Before installing the kit

Check identity, packages, available storage and the serial device over SSH. These commands read state only. Replace the driver name if necessary.

```sh
ubus call system board
cat /etc/apk/arch
df -h /overlay /tmp
for p in ppp socat kmod-usb-serial-keyspan ip-full firewall4 nftables; do
    apk info -e "$p" >/dev/null 2>&1 || echo "Missing $p"
done
ls -l /dev/ttyUSB*
dmesg | grep -Ei 'keyspan|ttyUSB|usb.serial'
```

With the recommended tools, use `lsusb`, `stat /dev/ttyUSB0` and `ss -lnt`. Check that ports 6400 and 7701 are free. Return to the [installation steps](../README.md). Review [network prerequisites](NETWORK.md) before reserving an address.

## Evidence and limits

The offline One profile and six matching package indexes resolved all seven selections with apk in a disconnected ARM VM. The calculations started from an empty package database. The minimal, recommended and extended selections resolved to 173, 259 and 314 packages respectively, including dependencies. The four alternative driver checks used the minimal list. No custom image was submitted, built or flashed. Package counts and unpacked sizes do not determine firmware image size or available flash. See [how to repeat the tests](VM.md).
