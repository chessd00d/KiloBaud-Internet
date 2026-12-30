# KiloBaud Internet v0.1.1

> **AI disclosure** — We used OpenAI Codex to help engineer, test and document KiloBaud Internet. Review the installer and network policy before using them in your lab.

**[Quick Start](QUICKSTART.md)** · [Firmware guide](docs/FIRMWARE.md) · [Licence](COPYING) · [Attribution](NOTICE.md) · [Branding](BRANDING.md) · [Hardware freedom](HARDWARE-FREEDOM.md)

Turn an **OpenWrt One** into a dial-up ISP for a retro computer. Plug a real RS-232 port into the One through a null-modem cable and a USB serial adapter. Dial a simulated number and negotiate IPv4 over PPP at a fixed **57,600 bit/s** serial setting. The phone line is fictional. The IP traffic is real.

**Public Preview candidate for a trusted lab.** One caller, OpenWrt **25.12.7**, no telephone line or external account server required. The earlier v0.1.0 kit passed 20 consecutive calls on an OpenWrt One with two Keyspan adapters. Testing used an existing configured router. A factory-fresh deployment, cold boot and flash recovery still need physical validation.

## A call in a terminal

```text
AT
OK
ATDT01865123123
CONNECT 57600
KiloBaud Internet | 57600 bps | Hold on to your mouse.
Please don't pick up the phone.
Starting PPP...
```

This shortened example shows the first welcome message. Extra modem status lines depend on the initialisation commands. A dialler may hide the text and begin PPP immediately. Use numbers printed here and in the busy list **only inside the simulator**. Historical numbers may have been reassigned. Never dial them on a telephone network.

## Choose the connection you need

| Mode | What the caller gets | What you need |
| --- | --- | --- |
| Standalone | A PPP link with a local peer. No upstream forwarding or DNS is added. | One free serial port and a fresh installation. |
| [Static Proxy ARP](docs/NETWORK.md) | A reserved address on the lab LAN, bidirectional LAN traffic and upstream access if the gateway allows it. | An existing non-masqueraded, trusted uplink with a default route, IPv4 forwarding, a reserved address and a reachable DNS resolver. |

The usual home-router arrangement with separate LAN and masqueraded WAN needs a different network design. Keep the standalone profile if the prerequisites do not fit. The installer leaves existing interfaces and default routes alone. Applying the optional profile changes firewall rules, PPP settings and the line's PAP rule.

## How it works

[KiloBaud-Modem v0.1.0 (r7)](https://github.com/chessd00d/tcpser/releases/tag/v0.1.0) is a separate, frozen dependency. It answers Hayes commands and owns the port. The ISP installer adds the supervised service, a local PPP server, fictional credentials, rotating welcome messages and optional Proxy ARP.

```text
Computer → null-modem cable → USB RS-232 adapter → tcpser
  → 127.0.0.1:7701 → socat → pseudo-terminal → pppd → kb-dial0
  → optional Proxy ARP profile → selected upstream firewall zone → existing gateway
```

The installer refuses existing modem files. It cannot upgrade an older ISP kit. The modem and ISP have separate release cycles. The ISP uses OpenWrt's stock procd, socat, pppd and firewall4 alongside the custom modem package.

## What you need

- Start with the [OpenWrt One firmware guide](docs/FIRMWARE.md). It includes [minimum packages](firmware/minimal.txt), a [recommended LuCI and diagnostics list](firmware/recommended.txt) and optional lab extras for the [Firmware Selector](https://firmware-selector.openwrt.org/). Keep the device defaults and append one selection. Check that the stable release matches this kit.
- OpenWrt One, matching OpenWrt 25.12.7 package feeds and root shell access. The modem APK is unsigned and specific to `aarch64_cortex-a53`. Its SHA-256 is pinned. Only this local package is installed using the APK trust exception.
- A USB adapter with true RS-232 levels. Keyspan USA-19HS is the reference adapter from the earlier lab. Use a full-handshake null-modem cable carrying TX/RX, ground, RTS/CTS and DTR to DSR/DCD. Never use a TTL serial lead. For the caller, the previous Windows 11 lab used motherboard COM1. The Windows Keyspan driver froze the earlier test PC.
- A spare address reserved outside DHCP and all other allocations on a directly connected trusted upstream if you want LAN access. The upstream gateway must already provide routing and any necessary Internet NAT. No upstream TCP port mapping is created.

**Anyone with access to the line can log in.** PAP sends credentials in clear text. Use dummy values. The optional Proxy ARP profile permits sessions in both directions between the caller and the selected zone. Isolate unpatched computers and keep administrative networks separate.

## Get the installer

For v0.1.1, use the **versioned installer ZIP and matching checksum** with the [Quick Start](QUICKSTART.md). You can build both files offline once you have the modem archive. GitHub's automatic source archives lack the packaged modem.

### Build from source on a workstation

Obtain the original release asset `KiloBaud-Modem-v0.1.0-r7.zip` from the [modem release](https://github.com/chessd00d/tcpser/releases/tag/v0.1.0). Use the maintainer ZIP. With Python 3.12, run the following from the ISP repository root.

```sh
python kit.py /path/to/KiloBaud-Modem-v0.1.0-r7.zip
```

This creates a ZIP and checksum under `dist/`. The builder checks the original modem release against a pinned digest and runs offline. The kit includes the KiloBaud Internet licence, notices and policies, plus the complete KiloBaud-Modem release with its own source, licence and credits under `source/`. The ISP repository itself tracks no APKs or router backups.

### Verify and extract on a workstation

Compare the ZIP's SHA-256 with a trusted digest before extraction. The accompanying checksum helps detect corruption. Run these commands in the directory containing both files. Stop on any verification error.

```sh
sha256sum -c KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip.sha256
unzip KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip
cd KiloBaud-Internet
sha256sum -c SHA256SUMS
```

Extract on your workstation and transfer the entire extracted directory to temporary storage such as `/tmp/KiloBaud-Internet` on a disposable test system. Use binary transfer to preserve line endings. Run the installation commands as root in that directory. The ZIP's contents are the same for every lab. Choose your own adapter and network values during installation.

## Installation sequence

1. Back up the system and confirm the modem port is unused. Review the package and device selection. Run each command separately. On a fresh system `check` reports missing stock packages. Review the list before installing. After installation it checks required packages, files, executable permissions and recovery kit checksums. A pass does not establish that the adapter is connected or that the service has started.

```sh
sh install.sh check keyspan /dev/ttyUSB0
sh install.sh install keyspan /dev/ttyUSB0
sh install.sh check
```

The default driver is `keyspan`. The other choices `ftdi`, `pl2303`, `cp210x` and `ch341` request the corresponding stock USB serial kernel modules. They are unvalidated candidates. Use `existing` for a driver already installed. The wrapper accepts `/dev/ttyUSB0` through `/dev/ttyUSB99`. It waits for the device at startup. Check its identity before starting the service. The installer does not discover which physical adapter belongs to a caller.

2. Choose a connectivity profile **before enabling the service**. The initial peer is 10.66.7.1 and the standalone client is 10.66.7.10. This setting adds no forwarding policy or DNS. Existing firewall policy still applies. For upstream access follow the [Proxy ARP guide](docs/NETWORK.md).

3. Enable the service and start it.

```sh
/etc/init.d/tcpser enable
/etc/init.d/tcpser start
ubus call service list '{"name":"tcpser"}'
```

4. Set the client and its dial-up connection to **57600 bit/s, 8N1, hardware flow control**. Use a generic Standard 56000 bps Modem with PPP IPv4, automatic IP and DNS, PAP and fictional credentials such as `demo` and `dummy`. Dial `01865123123`. A terminal can test `AT`, `ATI0` and `ATDT01865123123`, but a PPP dialler must finish negotiation. Close the terminal first. The banner may be hidden by the dialler. Selected historic numbers return busy. No dialled string can select a remote host in simulator mode.

5. Check the caller's IP, DNS and route. Test the peer first, then the gateway, DNS and a service beyond the gateway. Test an inbound connection from a LAN host to a known service on the caller. Check that the client firewall allows it. After hangup verify the peer route and proxy ARP entry disappear. Redial before considering the setup complete.

## Configuration

| Location | Purpose |
| --- | --- |
| `/etc/config/tcpser` | UCI line1 device, fixed 57600, banner and busy switches |
| `/etc/tcpser/modem.conf` | Modem identity, diagnostics and profile settings |
| `/etc/tcpser/profile-0.bin` | Created on a changed modem profile save with the standard factory configuration |
| `/etc/tcpser/messages` | One welcome message per line. Rotation restarts on boot. |
| `/etc/tcpser/busy-numbers` | One numeric simulator entry per line |
| `/etc/ppp/peers/kilobaud` | PPP options and addresses |
| `/etc/tcpser/dialup.pap` | Per-line PAP rule. Global PAP credentials stay untouched. |
| `/etc/init.d/tcpser`, `/etc/tcpser/run` | procd service and two foreground processes |
| `/lib/upgrade/keep.d/kilobaud`, `/etc/tcpser/recovery/` | Backup list, installer and pinned package |

Edit between calls and restart the service. OpenWrt's standard firewall page can display the added zone and rules. There is no custom LuCI interface or hotplug script. See [recovery and removal](docs/RECOVERY.md) and the [AT chart](https://github.com/chessd00d/tcpser/blob/v0.1.0/docs/AT-chart-r7.md).

## What has been tested

The v0.1.1 installer has been tested only in isolated OpenWrt VMs. In the earlier physical test, ten direct calls and ten redials passed at 57,600 bit/s. The first call included verified file transfers in both directions, Internet access over HTTPS and a LAN workstation reaching the caller. A second Keyspan and an isolated PPP client simulated the retro computer over a real null-modem cable. The operator preserved a pre-existing Proxy ARP firewall policy during the controlled replacement. Use the installer only on a fresh installation.

Two isolated OpenWrt boots and four successful virtual calls also exercised automatic startup, package recovery and removal. See [test procedure, hardware results and limitations](docs/VM.md) and [backup and recovery](docs/RECOVERY.md).

## Licence and attribution

**KiloBaud Internet — developed by [chessd00d](https://github.com/chessd00d) and the KiloBaud Internet contributors.**

Copyright © 2026 chessd00d and contributors.

KiloBaud Internet is licensed under the **[GNU General Public License, version 3 only](COPYING) (GPL-3.0-only)**.

You are welcome to use, study, modify and redistribute this software, including for commercial purposes, subject to the licence terms. See [NOTICE.md](NOTICE.md) for attribution and the scope of this licence.

The KiloBaud Internet name and branding are reserved. Please see our [Branding](BRANDING.md) and [Hardware Freedom](HARDWARE-FREEDOM.md) policies for information about officially approved products.

## Third-party software

KiloBaud Internet uses [KiloBaud-Modem](https://github.com/chessd00d/tcpser), derived from [Jim Brain's tcpser](https://github.com/go4retro/tcpser). The modem retains its original GPL-2.0-or-later licence, source code and acknowledgements.
