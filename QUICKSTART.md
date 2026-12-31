# First call with the native KiloBaud Internet package

> **AI disclosure** — OpenAI Codex assisted with engineering, testing and documentation. The service scripts were tested on an OpenWrt One. The final r2 package and clean installation were tested in VMs.

## Before installing

This guide starts with a **clean OpenWrt 25.12.7 lab system**. [Download the two packages and both checksum files](README.md#download-two-packages). If you already use the ZIP preview, `tcpser` r7 or an older ISP APK, stop here. A direct installation cannot migrate saved profiles, boot state or an active Proxy ARP configuration. Never force an overwrite. Keep a separate management path and a protected off-device backup.

Choose the matching release and target on the [OpenWrt Firmware Selector](https://firmware-selector.openwrt.org/). Keep the board defaults. For a custom image on the One, a useful set of additions is `socat kmod-usb-serial-keyspan ip-full`. Retain the default PPP package. The ISP APK depends on `ppp`, `socat` and the exact modem package. For a Keyspan USA-19HS add `kmod-usb-serial-keyspan`. Other USB serial chipsets need their own compatible driver. Optional Proxy ARP uses firewall4, nftables and `ip-full` or `ip-tiny`. If desired, add `luci-ssl`, `nano-full`, `usbutils`, `coreutils-stat` and `coreutils-stty` for administration. Ordinary APK installation does not require a reflash or an SDK on the router.

On OpenWrt check the firmware, the package architecture and available devices.

```sh
cat /etc/openwrt_release
cat /etc/apk/arch
apk info -e tcpser
apk info -e kilobaud-internet
ls -l /dev/ttyUSB*
```

If either package check reports an installation, review it before proceeding. On an empty system the two checks can exit with a nonzero status. On a One with a Keyspan and no driver yet, use the matching firmware feeds to install it.

```sh
apk update
apk add kmod-usb-serial-keyspan
dmesg | tail -n 30
ls -l /dev/ttyUSB*
```

For the reference OpenWrt One expect `mediatek/filogic` and `aarch64_cortex-a53`. Keep the modem attached to the router. Use a full-handshake RS-232 null-modem cable with crossed TX/RX, RTS/CTS, signal ground and each DTR connected to the opposite DCD and DSR. A TTL cable is electrically incompatible. For a Windows test PC prefer the motherboard UART. The Windows-side Keyspan driver previously froze our test PC.

For a full-handshake DE-9 cable between two PC-style ports use the following connections. Check pin numbers on the connectors. A three-wire cable lacks the signals used for flow control and hangup.

| Router adapter | Retro computer |
| --- | --- |
| 2 RX | 3 TX |
| 3 TX | 2 RX |
| 5 ground | 5 ground |
| 7 RTS | 8 CTS |
| 8 CTS | 7 RTS |
| 4 DTR | 1 DCD and 6 DSR |
| 1 DCD and 6 DSR | 4 DTR |

## Install two packages

Run these commands on the **PC** in the folder containing the four downloads. Replace `ROUTER_ADDRESS` with your router's management address. The example uses the OpenWrt One. Check the SSH host key before accepting the connection. OpenSSH's `-O` option uses the SCP protocol for routers without an SFTP server.

```sh
scp -O kilobaud-internet-0.2.0-r2.apk kilobaud-internet-0.2.0-r2.apk.sha256 kilobaud-modem-0.2.0-r2-aarch64_cortex-a53.apk SHA256SUMS root@ROUTER_ADDRESS:/tmp/
ssh root@ROUTER_ADDRESS
```

Continue in that **router SSH session**. Use the matching modem name for your architecture. If building locally, use the [ISP build guide](packaging/README.md) to generate the ISP package and checksum first.

```sh
cd /tmp
isp=kilobaud-internet-0.2.0-r2.apk
modem=kilobaud-modem-0.2.0-r2-aarch64_cortex-a53.apk
sha256sum -c "$isp.sha256"
awk -v name="$modem" '$2 == name' SHA256SUMS | sha256sum -c -
```

Require an explicit `OK` for each file. These packages are unsigned. Use the trust exception only for these verified files. Update the matching feed lists and review the proposed transaction. Install the actual adapter driver separately if absent.

```sh
apk update
apk --allow-untrusted --simulate add "./$modem" "./$isp"
```

Stop on any conflict, unexpected removal, wrong architecture or temporary-root warning. With a satisfactory plan run

```sh
apk --allow-untrusted add "./$modem" "./$isp"
kilobaud-modem -V
readlink /usr/bin/tcpser
uci show kilobaud-internet
```

The ISP starts disabled and leaves your network and firewall alone. The compatibility link points to `kilobaud-modem`. The two settings files have different jobs. `/etc/config/kilobaud-internet` sets the line, banner, busy responses and opt-in. `/etc/kilobaud-modem/modem.conf` sets the modem identity, controls and saved-profile location.

## Enable one line

Review the tty name. Only the configured `/dev/ttyUSB0` through `/dev/ttyUSB99` device is used. The single-line service requires 57600 bit/s. If the adapter is missing, the launcher waits for the chosen device name. On systems with multiple adapters, verify assignments after a reboot.

```sh
uci set kilobaud-internet.line1.device='/dev/ttyUSB0'
uci set kilobaud-internet.line1.enabled='1'
uci commit kilobaud-internet
/etc/init.d/kilobaud-internet enable
/etc/init.d/kilobaud-internet start
ubus call service list '{"name":"kilobaud-internet"}'
```

Set both the PC modem and dialler to **57600, 8N1, RTS/CTS**, with XON/XOFF off. In a terminal try `AT` and `ATI` for `OK` and the configured identity. Dial `ATDT01865123123` through the simulator only. Expect `CONNECT 57600`, a brief greeting and PPP. Close the terminal to drop DTR before using a dialler. Choose a standard analogue modem, PAP, automatic IPv4 and a disposable username and password. Never enter real account credentials. The simulator accepts dummy PAP values and does not validate a subscriber database.

Standalone PPP uses peer `10.66.7.1`, client `10.66.7.10` and transient interface `kb-dial0`. Check `ip -4 addr show dev kb-dial0` on the router. Standalone mode adds no LAN forwarding policy or upstream DNS. A client's Internet test can fail even after PPP succeeds. The existing firewall may also block a ping to the peer. Check the negotiated address and interface first. Hang up and confirm the interface disappears.

## Troubleshooting your first call

| Symptom | Check |
| --- | --- |
| No ttyUSB device | Run `lsusb` if installed and check `dmesg` for driver or firmware errors. |
| No OK or garbled replies | Match 57600 at both ends, check the null-modem wiring and close other applications using the port. |
| Windows error 692 | Check both the modem's maximum port speed and the dial-up connection's saved speed. Check the modem log for the first failed AT command. |
| BUSY | The dial string may appear in `/etc/kilobaud-internet/busy-numbers`. Try `01865123123`. |
| CONNECT followed by strange characters | A terminal can display binary PPP frames. Hang up and connect with a PPP dialler. |
| PPP never connects | Run `logread -e pppd`. Check PAP support, automatic IPv4 and a non-empty dummy username. |
| The next call fails | Check that the client lowers DTR on close. Check DCD and DSR wiring and that `kb-dial0` disappeared. |

## Optional Proxy ARP

Only use a trusted, routed IPv4 lab. This profile permits traffic in both directions between the reserved caller address and all IPv4 addresses reachable via the selected upstream zone. It grants the caller ping to the PPP peer. It creates no WAN port forwarding, NAT or broadcast bridge. Consider the risk to an unpatched retro system.

Reserve a unique address outside all other assignments on the router's directly connected upstream subnet. Confirm IPv4 forwarding, working DNS and the default route via a non-masquerading firewall zone. Finish any active call and stop the idle ISP. Set `net` to the OpenWrt logical interface and `caller` to that reserved address. The values below are examples for a fictional subnet.

```sh
/etc/init.d/kilobaud-internet stop
net=backhaul
caller=192.0.2.201
kilobaud-proxyarp plan "$net" "$caller"
```

The helper uses the first available upstream IPv4 DNS address at application time. Supply a reachable resolver as the final argument on both commands if necessary. Check the proposed device, zone, DNS, firewall rules and peer settings. Application saves the original files, changes PAP, peer and firewall settings and reloads firewall4. Only proceed with a verified reservation, fallback access and backup.

```sh
KILOBAUD_RESERVED="$caller" kilobaud-proxyarp apply "$net" "$caller"
/etc/init.d/kilobaud-internet start
```

Redial and check `ip -4 route show` and `ip neigh show proxy`. Test the peer, upstream gateway, DNS and a service on the caller from a separate LAN peer. Check client firewall policy and routing if replies fail. Both the host route and proxy neighbour should disappear on hangup. To revert, stop the idle service, review the saved files in `/etc/kilobaud-internet/proxy/` and run `kilobaud-proxyarp remove` **before** uninstalling. If protected files have changed, review manually. APK removal does not remove firewall rules.

## Operations and recovery

Edit `/etc/kilobaud-internet/messages` or `busy-numbers` in that directory. One line is one message or one numeric busy token. Restart the idle service to reload numbers. Use `logread` and `ubus call service list` for failures. Look for a competing process, wrong tty, unsupported speed, missing driver, incorrect cable or a disabled UCI switch.

Back up only after hangup. Record both `uci get kilobaud-internet.line1.enabled` and `/etc/init.d/kilobaud-internet enabled` (exit status zero means enabled). Stop the idle service. Review `sysupgrade -l` for the [settings and profile list](packaging/README.md). Add any custom profile path to the standard backup selection. Use LuCI or `sysupgrade -b /tmp/kilobaud-backup.tar.gz` and transfer the archive securely off the router. Backups can contain credentials. Keep the firmware identity, matching APKs, checksums and driver selection separately.

On a matching clean replacement install the drivers and both packages first. Restore the configuration with standard OpenWrt tools, remembering a full restore can replace management and firewall settings. Confirm the tty, reservation, peer, UCI settings and boot state before returning the line to use. Explicitly re-enable the init service if previously enabled and start it. Verify a call after reboot. If moving to a different network, retain the new router configuration and migrate only appropriate line preferences, messages, busy numbers, modem settings and optional saved profiles. Plan Proxy ARP again on the new network.

When removing, first undo any active Proxy ARP profile as above. Disable and stop the idle service, review `apk --simulate del kilobaud-internet`, then remove only the intended package. APK can retain edited conffiles and leave replacement defaults with `.apk-new` suffixes on reinstall. Review them before enabling startup.
