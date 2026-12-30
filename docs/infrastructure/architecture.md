# Infrastructure

[Homelab](../../README.md)

## Objective

I built a segmented Windows and Linux environment for security investigations, infrastructure changes and controlled research.

## Implementation

Proxmox VE runs on a host with 64 GB RAM and 1 TB NVMe storage. OPNsense provides routing, firewalling, DNS and DHCP.

| Zone | Workloads |
|---|---|
| Management | Xubuntu administration workstation |
| Servers | DC01 — Windows Server 2025, AD DS and DNS |
| Workstations | Two domain-joined Windows 11 clients |
| Security | Wazuh and PatchMon |
| DMZ | Ubuntu / Nginx |
| Research | Kali Linux and Windows DFIR01 |

I separated administrative and standard domain accounts, organized systems using AD OUs and kept the web server internal. Proxmox host management uses the upstream network with host firewall controls and Tailscale.

## Result

I migrated the lab from a flat network to six VLANs, restored stable management connectivity and verified selected domain, web and monitoring paths. The physical host and sole DC remain single points of failure.

[Network design](network-design.md) · [Firewall policy](firewall-configuration.md) · [Troubleshooting](troubleshooting.md) · [Validation and backups](validation.md)
