# Infrastructure troubleshooting

[Infrastructure](architecture.md)

| Problem | Investigation and resolution |
|---|---|
| AD DNS returned NXDOMAIN through Unbound | Compared direct DC01 queries with Unbound responses. A local `test.` SOA exposed resolver-local zone handling; transparent handling for the AD zone restored host and SRV resolution. |
| OPNsense GUI failed during VLAN migration | Packet capture showed SYNs without a handshake. Firewall logs identified a private-network block before the HTTPS exception. Corrected rule order using console recovery. |
| Management networking failed after reboot | Inspected merged Netplan configuration and found conflicting DHCP and static definitions. Removed the DHCP conflict and confirmed persistent connectivity after reboot. |
