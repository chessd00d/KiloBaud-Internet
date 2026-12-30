# First installation milestone

The first milestone was a single dial-up line on OpenWrt 25.12.7 using KiloBaud-Modem v0.1.0 (r7). The original gates below were for an isolated VM. See the [validation report](VM.md) for subsequent physical testing.

| Gate | Required evidence in the disconnected ARM guest |
| --- | --- |
| Frozen modem | Check archive, APK and installed executable hashes. Exercise Windows-style AT initialisation and a simulated number. |
| PPP | Verify CONNECT, banner, PAP, IPCP, DNS assignment, hangup, cleanup and redial at the 57600 setting. |
| Connectivity | Test the peer, a LAN endpoint, DNS, a mock off-subnet service and a new connection initiated towards the caller. Verify proxy entry and /32 removal. |
| Service | Fresh install, opt-in procd start, genuine guest reboot with saved state, first call and redial, backup inspection and rollback. |

No custom hotplug. Preserve network configuration and existing PPP credentials. Require explicit approval of a reserved address before changing the firewall. Defer SQM integration, PPPoE, RADIUS, routed pools and a custom LuCI app until the single-line path is reproducible. VM evidence cannot validate USB drivers, a cable, physical timing, real Internet access or router flash recovery.
