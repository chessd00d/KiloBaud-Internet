# Static Proxy ARP

## Choosing an uplink

Use a dedicated trusted lab subnet with an existing IPv4 default route through its gateway. The One acts as an additional host on that subnet. Its management and failsafe interfaces stay as they are. This profile assumes the selected network carries both the LAN peers and upstream traffic. A router with separate downstream LAN and masqueraded WAN needs a different design. Never point this service at a public-facing WAN.

Pick an unused IPv4 address on the same subnet as the selected interface's first IPv4 address. Explicitly reserve it outside every pool, lease and static assignment. The installer cannot prove availability. The gateway, DNS server, router, caller and PPP peer must have appropriate distinct addresses. The resolver must be reachable through the upstream interface and must not be the One itself. Use a dedicated zone for the trusted uplink. Check every network and device covered by that zone before proceeding.

## Preview first

Include `ip-full` from the [firmware guide](FIRMWARE.md) or use an existing `ip-tiny` installation. The preview requires a readable active fw4 table, the selected zone's forwarding chain and successful neighbour inspection. If a zone has a source NAT chain, the installer checks it for masquerading. Independently review any custom rules or chains.

On a test installation, identify the logical UCI interface with `ubus call network.interface dump` and its zone with `fw4 network NAME`. The VM example uses **backhaul**, device **lab0**, zone **trusted**, router **192.168.50.130/25** and gateway **192.168.50.254**. Substitute the actual logical network name and reserved address in both commands.

Hang up first. If the service is running, stop it with `/etc/init.d/tcpser stop`. Run the commands below from the extracted kit directory or `/etc/tcpser/recovery`. Run the plan first and read the proposed changes before applying. After a successful apply, run `/etc/init.d/tcpser start` and redial.

```sh
sh install.sh proxyarp plan backhaul 192.168.50.201
KILOBAUD_RESERVED=192.168.50.201 sh install.sh proxyarp apply backhaul 192.168.50.201
```

Append a DNS IPv4 address to both commands for an explicit override. Otherwise the first IPv4 resolver from the live netifd status is copied at apply time. A subsequent DHCP renewal does not update the peer. Use a stable upstream addressing plan. Review and reapply if the subnet, firewall zone or resolver changes.

The plan prints the device, address, DNS, PPP peer and firewall additions. No changes are made by the plan. Apply only with the service stopped, no pending UCI edits and the address reservation confirmed. The installer checks the live default route, IPv4 forwarding, known neighbours, prefix and zone, then runs firewall validation and checks active rules. Review local policies and existing NAT separately. An interface with several IPv4 addresses, overlapping routes, policy routing or a shared zone needs additional review.

## What changes

- The server peer stays at 10.66.7.1. IPCP negotiates the caller address. The dedicated PAP rule restricts the assigned IP. One dummy username and password will do.
- The installer adds the `dialup` firewall zone and named rules to `/etc/config/firewall` and reloads fw4. In LuCI look under **Network → Firewall** and **Traffic Rules**. The caller may ping its PPP peer. Other unsolicited access to the One from that zone is rejected. Forwarding is permitted for the caller's assigned /32 to and from all IPv4 addresses reachable through the selected zone.
- During a call, stock pppd creates `kb-dial0`, a /32 route and a proxy neighbour entry. The LAN reaches the caller via the One's Ethernet MAC. This is routed IPv4 unicast, with no bridging of broadcasts or multicast discovery. No general proxy sysctl, new default route, NAT, SQM or custom hotplug is installed.
- The peer and PAP files and the original firewall are saved under `/etc/tcpser/proxy/`. The plan does not modify `/etc/config/network`. Review `/etc/ppp/peers/kilobaud` for the actual addresses. These peer values do not have a custom LuCI editor.

## Verification and rollback

```sh
ip -4 addr show kb-dial0
ip -4 route show 192.168.50.201/32
cat /proc/net/arp
nft list chain inet fw4 forward_dialup
```

After the caller hangs up the interface, /32 route and published neighbour must be gone. Stop the service and run `sh install.sh proxyarp remove` from the kit. The operation refuses changed firewall, peer or PAP files so later work is not overwritten. If that happens, compare the saved originals and live files before reconciling manually. Keep management access available throughout.
