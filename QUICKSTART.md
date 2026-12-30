# Quick Start · Your first KiloBaud Internet v0.1.1 call

> **AI disclosure** — OpenAI Codex assisted with software engineering, testing and documentation. Review the setup before connecting a vintage computer to your network.

You can try the modem with a terminal program even if your retro computer has no TCP/IP software yet. Then use a PPP dialler to get an IP address. Start with a standalone call. You can add access to your lab LAN later.

**Already have a working KiloBaud server?** Skip to **4. Make a call**. The installer refuses to overwrite an existing installation.

## 1. Connect the hardware

```text
Retro PC COM port ── RS-232 null-modem cable ── USB RS-232 adapter ── OpenWrt One
```

- Use an **OpenWrt One running OpenWrt 25.12.7** with SSH access from a modern computer. Keep a separate management connection and an off-device backup. No phone line, analogue modem or credit card required.
- One USB serial adapter goes on the **router**. We tested the Keyspan USA-19HS. A native serial port on the retro PC is ideal. Avoid the Windows-side Keyspan driver combination that froze our Windows 11 test PC.
- Use a full-handshake null-modem cable. It needs crossed TX/RX and RTS/CTS, signal ground and each end's DTR wired to the other end's DSR and DCD. A three-wire lead can pass text and still fail to signal a hangup. Use true RS-232 levels, never a TTL lead.
- Set the PC serial port and dialler to **57600 bit/s, 8 data bits, no parity, 1 stop bit, RTS/CTS hardware flow control**. Disable XON/XOFF. This preview has a fixed serial speed. A slower PC that cannot sustain it is outside the tested setup.

## 2. Prepare the One and get the kit

Follow the [firmware guide](docs/FIRMWARE.md) to check board, version and packages. For the reference Keyspan, append these names to the board defaults in the [OpenWrt Firmware Selector](https://firmware-selector.openwrt.org/). Keep the stock PPP package.

```text
socat kmod-usb-serial-keyspan ip-full
```

If the matching firmware and packages are installed already, skip reflashing. See the [recommended list](firmware/recommended.txt) for LuCI, SFTP and diagnostics.

For v0.1.1, follow “Build from source on a workstation” in the [README](README.md) or obtain a verified kit. Use both files from the same build. The source snapshot alone does not include the modem package.

- `KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip`
- `KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip.sha256`

Compare the ZIP's SHA-256 with the trusted build record. Stop if they differ. In Windows PowerShell, run these commands from the folder containing the kit, checking the hash before extraction.

```powershell
Get-FileHash .\KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip -Algorithm SHA256
Expand-Archive .\KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip -DestinationPath .\kb-0.1.1
Set-Location .\kb-0.1.1
```

On Linux use `sha256sum -c KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip.sha256` and then unzip the archive.

Copy the entire extracted `KiloBaud-Internet` folder to `/tmp/` on the One. For example, replace `ROUTER_IP` with your router's existing management address in both commands. Run from the folder containing the extracted directory. The uppercase O selects the classic SCP protocol for Dropbear.

```sh
scp -O -r KiloBaud-Internet root@ROUTER_IP:/tmp/
ssh root@ROUTER_IP
```

Verify the SSH host key. Use an empty destination directory. Files in `/tmp` disappear on reboot. The installed service lives outside it.

## 3. Install and start the modem

Run the following on the One as root, one command at a time. Stop on any error. Confirm the USB adapter is on the expected port and that no other program owns it. Substitute the correct device in both commands if necessary.

```sh
cd /tmp/KiloBaud-Internet
sha256sum -c SHA256SUMS
ls -l /dev/ttyUSB*
sh install.sh check keyspan /dev/ttyUSB0
```

Review the reported packages. The installer can fetch missing stock PPP, socat and driver packages from matching OpenWrt feeds. The supplied modem is an unsigned, hash-pinned local APK. Only install a kit you trust.

```sh
sh install.sh install keyspan /dev/ttyUSB0
sh install.sh check
/etc/init.d/tcpser enable
/etc/init.d/tcpser start
/etc/init.d/tcpser status
```

The first installation starts with a standalone PPP profile. These commands leave your current network interfaces and firewall policy in place. Take a [new backup](docs/RECOVERY.md) once you are happy with the setup.

## 4. Make a call

On the retro PC open a serial terminal such as HyperTerminal, PuTTY or the terminal mode of your favourite BBS software. Select the connected COM port and the settings in step 1. Type each line and press Enter. Characters may be invisible if echo is off.

| Type | Look for |
| --- | --- |
| `AT` | `OK` |
| `ATI` | `KiloBaud KB-56` with factory settings |
| `ATDT01865123123` | `CONNECT 57600`, a KiloBaud welcome message and `Starting PPP...` |

Use this number **only with the simulator**. The modem never places a telephone call. A few historical ISP numbers deliberately return `BUSY`.

If the terminal shows strange characters **after** the welcome message, PPP may have started sending binary frames. Close the terminal with DTR drop enabled to hang up and free the COM port. Do not leave it open while dialling from another application.

## 5. Connect with PPP

Use a PPP-capable dialler such as Windows Dial-Up Networking. Select a generic Hayes-compatible modem on the same COM port. These are the settings to look for in a vintage client. Menu names vary.

| Setting | Value |
| --- | --- |
| Number | `01865123123`, tone dial, no outside-line prefix |
| Maximum port speed | `57600` in both modem and connection settings |
| Wait for dial tone | Off |
| Protocol | PPP over the serial modem, TCP/IP (IPv4) |
| Authentication | PAP, example username `demo` and password `dummy` |
| Address and DNS | Obtain automatically |
| Login script or terminal window | Off for direct PPP |

**Use throwaway credentials.** The line accepts arbitrary credentials and PAP sends them in clear text. The banner requires no response. A dialler can hide it.

In standalone mode look for caller address `10.66.7.10` and peer `10.66.7.1`. The One can confirm the link with `ip -4 addr show kb-dial0`. A message about no Internet access is expected at this stage. A successful login does not guarantee that the existing firewall allows ping.

## 6. Optional LAN and Internet access

Disconnect first and run `/etc/init.d/tcpser stop` on the One. Reserve an unused address outside DHCP on a trusted, directly connected lab network. Review the [Proxy ARP guide](docs/NETWORK.md), including the firewall changes. It explains how to preview the plan, confirm the reserved address and undo the changes. Do not copy the example addresses into your network unchanged.

The selected zone permits traffic in both directions for the caller. Keep vintage systems away from untrusted and administrative networks. Use an existing non-masqueraded uplink with an upstream gateway and resolver. Internet access depends on that gateway. A conventional home router with separate LAN and masqueraded WAN requires a different design.

After applying the profile, restart the modem, redial and check for the reserved address. Try the PPP peer, gateway and a local service first. A small plain HTTP page on your own lab server makes a good test for an old browser. Modern HTTPS sites may require newer TLS than the browser supports.

## If it won't dial

| Symptom | First check |
| --- | --- |
| No reply to `AT` | Confirm the port, cable, free COM port, service status and `/etc/config/tcpser` device. |
| Garbled replies before dialling | Match 57600 and 8N1 on both ends. Check the dialler's own port setting. |
| `CONNECT` but no address | Close the terminal, verify PAP and PPP, then inspect `logread -e pppd` on the One. |
| Cannot redial | Check that DTR drops on close and that the cable carries carrier detect. |
| Need to stop the line | Hang up, then run `/etc/init.d/tcpser stop` on the One. See [recovery and removal](docs/RECOVERY.md) for uninstall instructions. |

See the [README](README.md) for configuration paths, the [AT command chart](https://github.com/chessd00d/tcpser/blob/v0.1.0/docs/AT-chart-r7.md) for modem behaviour and the [validation report](docs/VM.md) for exactly what was tested.
