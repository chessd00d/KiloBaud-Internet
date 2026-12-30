# KiloBaud Internet validation

## Earlier OpenWrt One physical test, 30 December 2026

The historical hardware test used a pre-v0.1.1 installer on OpenWrt One 25.12.7 with the required packages already installed. Its ZIP had SHA-256 `26151d7f25717bc36a6aad4205bf8e6c063ded551e46f5f47bf9697512b521f3`. Since then, changes to script headers have changed payload hashes. The current kit's `SHA256SUMS` covers the v0.1.1 runtime payload. The v0.1.1 tests used isolated VMs only.

### Setup

The existing r7 lab service and system configuration were backed up off-device. Before touching the installation, a separate isolated VM rehearsed a timed rollback to the earlier r7 package, then a successful replacement. On hardware the operator armed a temporary rollback guard, stopped the idle line and set aside just the old ISP files after removing its modem package. The normal kit then ran its check, install and check sequence. The active firewall already matched the expected Proxy ARP rules exactly. The operator preserved that firewall and carried the reserved caller address and DNS into the new PPP settings. This was a controlled replacement on one configured appliance. The kit does not automate migration.

For a comparable test, start with the [normal installation](../README.md) and a [reserved address](NETWORK.md). Use an independent management link. Connect two Keyspan USA-19HS adapters to a USB hub and join their DB9 connectors with a full-handshake null-modem cable. Assign the first adapter to the installed modem. Give the second to a test client with its own network namespace and no external route other than PPP. On this run the second client also used a private mount namespace for temporary files and PPP settings. A separate LAN workstation checked the proxy entry independently. No physical telephone service or Windows RAS session was used.

### Test sequence and results

1. Check exclusive tty ownership, 57600 8N1 with RTS/CTS, identity and carrier. Send `AT&FE0V1&C1&D2S95=47S0=0` followed by `ATS7=60L0M1&K3N1X3`. Verify S95 reads 047. An entry in the supplied busy list and its last-number redial both returned BUSY.
2. Alternate ten `ATDT01865123123` calls with ten `ATDL` redials inside the simulator. Repeat the Windows-style initialisation before each. All 20 returned CONNECT 57600 and the five welcome messages rotated four times. All 20 authenticated using dummy PAP credentials and negotiated the expected addresses and DNS. Both the peer route and proxy entry were checked on every call.
3. Send one 512-byte ICMP echo from caller to peer and one 256-byte echo in reverse on each call. All 40 received replies. Average round trips were 224.7 ms and 135.6 ms respectively. The first call also reached the upstream gateway and a public IPv4 address. A separate LAN host received all three replies from the caller and verified the proxy MAC.
4. On the first call resolve `example.com` using the negotiated DNS resolver. Fetch its HTTPS page through the caller's PPP interface with certificate verification. This returned HTTP 200. Transfer a separate 16,384-byte binary file in each direction between caller and peer using TCP, with listeners restricted to the caller address and PPP peer. Both received files matched the senders' SHA-256 digests. These are integrity checks, not sustained throughput benchmarks.
5. Drop DTR while both peers are active. Check DCD falls, the server interface, host route and proxy neighbour disappear, and AT works again. All 20 calls passed. The first took 26.921 s including extra tests. Median subsequent cycle time was 10.488 s including setup, tests and hangup.

Across 229 samples over 229.52 seconds the One averaged 6.72% aggregate CPU busy, peaked at 36.04% for one sampling interval and retained at least 832.34 MiB of available memory. This includes the test client and SSH monitoring. These observations apply to this workload only.

Configuration, startup links, active firewall rules excluding counters, addresses, routes and queues were compared with the baseline. The test made no changes to unrelated configuration. The service was enabled and running. Backups were checked before and after. The appliance stayed on the same boot. Cold boot, live rollback, full flash restore, a new router with default networking and other adapter models remain separate tests. Raw hardware records and site-specific recovery scripts are private.

## Reproducing the isolated OpenWrt test for v0.1.1

### Scope

Use the Python entry points below on the Windows workstation with the existing offline lab. **Never run the shell scripts under tests on a host or router.** They create guest network namespaces, replace virtual files, write to the disposable guest disk and reboot or power off the guest. The installer distribution deliberately excludes them.

The harness uses Python 3.12.16, the cached Windows QEMU ARM64 emulator with TCG, machine virt, Cortex-A53 CPU, 768 MiB RAM, serial console to a local file and a new 32 MiB state disk. It passes `-nodefaults -display none -nic none`. There is no emulated external NIC, USB passthrough, forwarded port, SSH, connection to a Windows dialler or live gateway. The machine boots the OpenWrt 25.12.7 armsr/armv8 kernel and stock rootfs with a small test overlay. It adds the compatible Cortex-A53 APK architecture only in the VM. The One instead uses mediatek/filogic. Do not interchange their kernel modules.

## Lab inputs

The local workspace has sibling directories. Keep them in this arrangement.

```text
KiloBaud-Internet/
KiloBaud-Publication/dist/KiloBaud-Modem-v0.1.0-r7.zip
OpenWrt-ISP/
  build/mkvm.py
  build/openwrt-25.12.7-armsr-armv8-generic-kernel.bin
  build/openwrt-25.12.7-armsr-armv8-rootfs.tar.gz
  build/qemu/                     Windows emulator, DLLs and share directory
  build/sqm/repo/                 five cached stock feed snapshots
  build/sqm/caller                ARM virtual IP232 caller
  inputs/profiles.json            One device defaults for the solver
  inputs/one-*.adb                six cached One indexes in tests/feeds.lock
  dual-keyspan/kbns-one          network namespace launcher
```

The input inventory and hashes are in `tests/lab.lock` in the ISP repository. The runner checks those files before importing the CPIO builder. `kit.py` checks the modem release ZIP separately. Sources for the nonstandard test helpers are in the existing engineering lab. See its `REPRODUCE.md`, `lab/inputs.tsv`, `lab/sqm/REPRODUCE.md`, `results/sqm/downloads.tsv`, `dual-keyspan/kbns.c`, `dual-keyspan/build-kbns.py`, `lab/sqm/caller.c` and `lab/sqm/compiler.py`. The latter includes the modem's `tests/probe.c` from the sibling development checkout. Retain the feed snapshots and compiler assets. An arbitrary public checkout alone cannot reproduce this lab. Building the end-user kit needs only the ISP source and pinned modem distribution.

## Commands

Run from the new repository root with Python 3.12 and assertions enabled. Preserve previous logs first if needed. Each invocation reuses the names in ignored `build/` and replaces the evidence in `results/` on a successful run. Run only one at a time.

```powershell
python -B tests/firmware.py
python -B tests/vm.py
python -B kit.py
python -B tests/verify.py
```

The first command uses a separate, disconnected 512 MiB ARM guest. It verifies the hashes in `tests/feeds.lock` for the One profile and six package indexes in the sibling lab. That lock records the original URLs for provenance. Preserve these exact files since indexes can change. The solver uses the stock keys, target architecture and an empty root with `apk --no-network --simulate add`. It checks the default board packages with LuCI and Attended Sysupgrade, then the [three package lists](FIRMWARE.md) and four driver substitutions. Look for seven successful selections, including CAKE and sqm-scripts in the two larger selections. See `build/solver.log` and the retained `results/firmware.txt`. This only exercises dependency resolution.

The second command passes the same in-memory payload and SHA256SUMS as the installer ZIP. The last two commands assemble the kit and compare each payload hash with the tested manifest. They also check the ISP licence, attribution, policies, local guide links and the frozen modem archive. The VM uses the stock signed cached packages for socat, ip-tiny and kmod-veth. ip-tiny provides route and neighbour inspection in the VM. kmod-veth provides the test link. pppd is part of the base image. APK can print a pre-init ubus warning and absent online index cache warnings. The test boots normal procd, ubus, netifd and fw4 after pre-init and uses no external package network.

For a clean replay run `git worktree add --detach ../KiloBaud-Internet-Verify HEAD` from the source checkout using a new directory name. Enter that sibling checkout, verify that `git status --porcelain` is empty and run the four commands above without changing the inputs. Only the evidence under `results/` should show tracked changes. Boot IDs and timings vary. For a kit-only check from a fresh checkout, run just the last two commands with the pinned modem archive. This uses the committed evidence and checks archive membership, checksums, documentation links and the tested file hashes. It cannot substitute for a new VM run. Rebuild with the same Python and zlib versions and compare both ZIP digests.

## Topology and checks

1. Boot a fresh initramfs. The only simulated Ethernet device is one end of a veth pair. The other end is in a gateway namespace. Network `backhaul`, device `lab0`, zone `trusted`, 192.168.50.130/25, default gateway and DNS 192.168.50.254. The mock service address 198.51.100.25 lives on the gateway loopback. These are guest-only examples.
2. Check a bad device, preflight, fresh installation using `existing`, refusal to install twice and the disabled service state. Refuse invalid network, out-of-subnet, network, gateway, local and invalid resolver addresses, and unconfirmed application. Check resolver override, preview and firewall preservation. Apply the reserved .201 profile. Verify nftables and the backup file list before starting.
3. Check rejection of a non-executable launcher and a failed nft query. The guest-only fixture verifies the physical launch script, then substitutes the IP232 loopback endpoint for the serial wait and device option in the temporary guest. The real modem binary, factory configuration, busy list, procd, socat, banner, PPP peer, firewall and PAP handling run unchanged. The fixture restores the original script and compares it to the kit before saving guest state or uninstalling. USB, hardware flow control and wire rate are outside this test.
4. The isolated client sends Windows-style `AT&FE0V1&C1&D2S95=47S0=0`, `ATS7=60L0M1&K3N1X3` and `ATDT01865123123`. It emulates serial pacing at 57600, checks carrier and passes the stream to stock pppd. Check the two consecutive welcome messages, PAP success, IPCP peer and DNS, peer echo and three gateway replies. The router's upstream address must reject the caller's echo. Resolve `web.kilobaud.test` against the negotiated resolver and compare all 8192 bytes delivered by the off-subnet TCP endpoint. The gateway initiates a new ping and TCP connection to a service on the caller. Check the kernel /32 and proxy entry. Terminate the client, verify cleanup and redial.
5. Reboot QEMU with the installation state on its private disk. The initramfs reconstructs the base and restores the saved guest /etc, modem executable, backup registration and package database before normal startup. The second boot receives no manual service start. Verify a different kernel boot ID, enabled service, successful calls and teardown. This exercises procd boot persistence independently of real NAND or a firmware upgrade.
6. Verify that later firewall edits block rollback. Restore the test snapshot, remove the profile and compare the original firewall, network and peer byte-for-byte. Simulate loss of the custom package, require the installed-file check to fail, recover an edited modem configuration, reinstall from the saved kit and run the check again. Remove the installation with explicit confirmation and verify the unrelated network and firewall configuration survives.

The guest records evidence on its serial console. `build/boot.log` is the last raw run. The cleaned log `results/boot.log` and tested input manifest `results/tested.sha256` are retained locally. The manifest's APK and installer paths are relative to the kit, the test files are relative to the source checkout. Each call deliberately sends a ping to the One's simulated management address that must fail. The four 100% loss lines are these rejection checks. The test requires no public DNS or Internet service, so real Internet access is not established by a passing VM run.
