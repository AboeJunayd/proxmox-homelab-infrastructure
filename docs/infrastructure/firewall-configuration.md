# Firewall policy

[Infrastructure](architecture.md) · [Network design](network-design.md)

I enforce routed segmentation through ordered, stateful OPNsense rules: required services first, private-network restrictions next, selected internet access last.

| Traffic | Allowed service |
|---|---|
| Management → infrastructure | Required SSH, HTTPS, DNS and ICMP |
| Windows clients → DC01 | DNS and required AD services |
| Windows clients → Web01 | HTTP |
| Enrolled hosts → Wazuh | TCP 1514 |
| Enrolled hosts → PatchMon | TCP 443 |
| Selected guests → local gateway | DNS, ICMP and NTP (UDP 123) |
| Selected guests → internet | TCP 80/443 after private-network restrictions |

## Research isolation

Kali and DFIR01 use a separate VLAN. New connections from other zones are blocked. Research guests can query gateway DNS, but other firewall access, private destinations and IPv6 are blocked by the configured policy. IPv4 web egress is allowed outside the private-network alias; it is not restricted to update servers.

![Security VLAN rule configuration](../../screenshots/firewall/security-vlan-rules.png)

*Historical screenshot before the PatchMon and NTP rule changes.*

Selected allowed and blocked paths were tested; full IPv4 and IPv6 isolation has not been independently validated.
