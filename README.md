# Proxmox Cybersecurity Homelab

A segmented Windows and Linux lab built to develop practical security operations skills through controlled testing, investigation and troubleshooting.

**Operational baseline: 10 virtual machines across 6 VLANs.**

## Architecture

Proxmox VE hosts the environment. OPNsense provides routing, firewall controls and outbound connectivity through a VLAN-aware internal bridge.

```mermaid
flowchart TD
    UP["Upstream network"] --- WAN["vmbr0 · WAN bridge"]
    WAN --- HOST["Proxmox host management"]
    WAN --- FW["OPNsense · Router and firewall"]
    FW --- LAB["vmbr1 · VLAN-aware internal bridge"]

    LAB --- MGMT["VLAN 10 · Management"]
    LAB --- SERV["VLAN 20 · Servers"]
    LAB --- WORK["VLAN 30 · Workstations"]
    LAB --- SEC["VLAN 40 · Security"]
    LAB --- DMZ["VLAN 50 · DMZ"]
    LAB --- RES["VLAN 60 · Research"]
    RES --- KALI["kali01 · Kali Linux"]
    RES --- DFIR["DFIR01 · Windows analysis VM"]

    MGMT --- XU["Xubuntu"]
    SERV --- DC["DC01 · AD DS / DNS"]
    WORK --- WIN["Two Windows 11 clients"]
    SEC --- WAZ["Wazuh"]
    SEC --- PATCH["PatchMon"]
    DMZ --- WEB["Nginx"]
```

*Lines show network attachment. Inter-VLAN access is controlled by OPNsense firewall policy.*

| VLAN | Zone | Subnet | Workloads |
|---|---|---|---|
| 10 | Management | 10.10.10.0/24 | Xubuntu administration workstation |
| 20 | Servers | 10.10.20.0/24 | Windows Server 2025 — AD DS and DNS |
| 30 | Workstations | 10.10.30.0/24 | Two domain-joined Windows 11 clients |
| 40 | Security | 10.10.40.0/24 | Wazuh manager, indexer and dashboard; PatchMon |
| 50 | DMZ | 10.10.50.0/24 | Ubuntu Server running Nginx |
| 60 | Research | 10.10.60.0/24 | kali01 — Kali Linux 2026.3; DFIR01 — Windows 11 |

OPNsense controls routed traffic between zones through service-specific firewall exceptions. The web service is internal, with no public port forward.

VLAN 10 contains the administration workstation. Proxmox host management remains on the upstream network, protected by host firewall controls and accessed remotely through Tailscale.

## Key Results

- Migrated the flat network into five VLANs, then added VLAN 60 for research.
- Established Active Directory, DNS and two domain-joined workstations.
- Connected three Windows and two Linux endpoints to Wazuh.
- Validated selected domain services, internal web access and network restrictions.
- Restored persistent management connectivity after investigating firewall rule order and conflicting Netplan configuration.
- Created seven VM backups, a Proxmox configuration backup and an OPNsense export.
- Deployed PatchMon across seven Linux and Windows hosts with an internal CA and a dedicated TLS reverse proxy.
- Validated a complete Web01 patch run: 135 outstanding APT updates reduced to zero, with service recovery after reboot.
- Implemented and validated automated Proxmox maintenance with graceful guest shutdown, kernel upgrade, host reboot and guest recovery.

## Validation Boundaries

On VLAN 60, DHCP, DNS and web access worked. The seven original backups predate kali01, DFIR01 and patchmon01.

Five active Wazuh agents were recorded at the final checkpoint. Specific Nginx and Sysmon ingestion, along with attack detection coverage, still require validation.

PatchMon enrollment is complete for seven hosts. Independent Windows patch validation, scheduled maintenance policies and alerting remain pending.

Backup archives passed compression integrity checks. An isolated VM restore has not yet been tested.

## Documentation

| Document | Contents |
|---|---|
| [Infrastructure Architecture](docs/infrastructure/architecture.md) | Components, design decisions and constraints |
| [Network Design](docs/infrastructure/network-design.md) | VLANs, addressing, routing, DNS and DHCP |
| [Firewall Configuration](docs/infrastructure/firewall-configuration.md) | Required traffic flows and policy structure |
| [Validation](docs/infrastructure/validation.md) | Recorded results and outstanding checks |
| [Troubleshooting](docs/infrastructure/troubleshooting.md) | DNS and management network investigations |
| [Wazuh Tuning](docs/wazuh/README.md) | Initial baseline, suppression scope and exported local rules |
| [Vulnerability Management](docs/vulnerability-management/README.md) | PatchMon deployment, PKI, seven-host enrollment and validated Web01 patch pilot |
| [Security Patching — 2026-12-23](docs/maintenance/2026-12-23-proxmox-security-patching.md) | Hypervisor upgrade, security patches and post-reboot validation |
| [Proxmox Maintenance Automation](docs/maintenance/2026-12-30-proxmox-maintenance-automation.md) | Automated shutdown, patching, reboot, guest recovery and systemd scheduling |
| [OPNsense Maintenance Automation](docs/maintenance/2026-12-30-opnsense-maintenance-automation.md) | Weekly firmware maintenance using the native cron scheduler |

## Next Steps

- Validate a controlled event from its source through to Wazuh.
- Perform an isolated restore and verify service recovery.
- Complete PatchMon maintenance policies, alerting and hardening.
- Develop investigation case studies that reference this infrastructure.

