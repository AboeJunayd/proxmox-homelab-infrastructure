# Proxmox Cybersecurity Homelab

I built this homelab to develop hands-on experience in security engineering, infrastructure automation, threat detection and vulnerability management across Windows and Linux.

## Projects

| Project | Focus |
|---|---|
| [Infrastructure](docs/infrastructure/architecture.md) | Proxmox, OPNsense, VLAN segmentation and Active Directory |
| [Vulnerability Operations](docs/vulnops/README.md) | Centralized patch visibility and automated maintenance |
| [Security Monitoring](docs/wazuh/README.md) | Wazuh, Sysmon and alert tuning |

## Architecture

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

OPNsense controls routed access between VLANs. Nginx is an internal application target; Kali and DFIR01 occupy the research network.

[Automation source files](scripts/vulnops/README.md)
