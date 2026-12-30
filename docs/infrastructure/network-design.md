# Network design

[Infrastructure](architecture.md)

- `vmbr0`: upstream network, OPNsense WAN and Proxmox management.
- `vmbr1`: internal VLAN-aware bridge, with no physical port or host IP.
- OPNsense carries the VLAN trunk; guests connect through tagged virtual NICs.

| VLAN | Zone | Subnet |
|---|---|---|
| 10 | Management | 10.10.10.0/24 |
| 20 | Servers | 10.10.20.0/24 |
| 30 | Workstations | 10.10.30.0/24 |
| 40 | Security | 10.10.40.0/24 |
| 50 | DMZ | 10.10.50.0/24 |
| 60 | Research | 10.10.60.0/24 |

DC01 provides DNS for domain members and forwards external queries to OPNsense. Other guests use their local OPNsense gateway; Unbound forwards AD-zone queries to DC01. Dnsmasq provides DHCP for workstation and research networks.

I retain console access for recovery during network changes. Inter-VLAN traffic is governed by [firewall policy](firewall-configuration.md); VLAN membership alone does not enforce endpoint isolation.
