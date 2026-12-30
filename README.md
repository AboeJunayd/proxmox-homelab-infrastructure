# Proxmox Cybersecurity Homelab

I built this lab to investigate security events and test infrastructure changes across Windows and Linux. It runs on one Proxmox host, so a failed update can take down my firewall, domain controller and monitoring at the same time.

**10 virtual machines · 6 VLANs · 1 physical host**

[**Vulnerability Operations**](docs/vulnops/README.md) · [Test results](docs/vulnops/validation.md) · [Wazuh and Sysmon](docs/wazuh/README.md)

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
| 40 | Security | 10.10.40.0/24 | Wazuh manager, indexer and dashboard, plus PatchMon |
| 50 | DMZ | 10.10.50.0/24 | Ubuntu Server running Nginx |
| 60 | Research | 10.10.60.0/24 | kali01 — Kali Linux 2026.3, DFIR01 — Windows 11 |

OPNsense controls routed traffic between zones through service-specific firewall exceptions. The web service is internal, with no public port forward.

VLAN 10 contains the administration workstation. Proxmox host management remains on the upstream network, protected by host firewall controls and accessed remotely through Tailscale.

## Engineering projects

### Vulnerability Operations

When a new advisory meant checking each host individually, I deployed PatchMon for a central view of missing updates. I verified the first web server inventory against APT, then automated the parts that still needed me at the console — starting idle VMs, checking dependencies, rebooting and verifying recovery.

- [Design and maintenance schedule](docs/vulnops/README.md) covers the host, firewall, permanent servers and on-demand guests.
- [Web server pilot](docs/vulnops/cases/2026-12-27-web01-patch-pilot.md) shows how I verified the drop from 135 outstanding packages to zero.
- [Maintenance tests](docs/vulnops/validation.md) separate operator-triggered runs, automated recovery and pending calendar runs.

### Monitoring and detection

I connected five endpoints to Wazuh and [indexed 73 Sysmon alerts from three Windows hosts](docs/wazuh/sysmon/README.md) in a 30-minute sample. My [tuning investigation](docs/wazuh/2026-12-19-tuning.md) started with a timing discrepancy between Windows and Wazuh. The [rule register](docs/wazuh/rules/README.md) records the scope and risks of each exception. Coverage of other event types and end-to-end Nginx ingestion still need separate tests.

## Infrastructure records

| Record | What I checked |
|---|---|
| [Architecture](docs/infrastructure/architecture.md) | Workloads, startup dependencies and single points of failure |
| [Network design](docs/infrastructure/network-design.md) | Migration from a flat network to five VLANs, then a sixth for research, with DNS and DHCP paths |
| [Firewall configuration](docs/infrastructure/firewall-configuration.md) | Intended service paths and tested restrictions, including research network egress |
| [Troubleshooting](docs/infrastructure/troubleshooting.md) | DNS forwarding, firewall rule order and a Netplan conflict that broke management access after reboot |
| [Validation and backups](docs/infrastructure/validation.md) | Domain services, web access, monitoring and the limits of archive checks |

The seven original VM backups predate both research machines and PatchMon. I later backed up DC01 separately before patching. I have yet to demonstrate recovery in an isolated restore test.
