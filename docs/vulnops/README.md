# Vulnerability Operations

[Homelab](../../README.md) · [Source files](../../scripts/vulnops/README.md)

## Objective

As my homelab grew, checking each system for missing patches became impractical. I deployed PatchMon for central visibility, then built an automated maintenance workflow using native operating system tools.

## Implementation

| Component | Approach |
|---|---|
| [PatchMon](patchmon.md) | Docker, internal PKI and central patch inventory |
| [Proxmox](proxmox.md) | Bash, systemd and guest lifecycle management |
| [OPNsense](opnsense.md) | Native firmware scheduling |
| [Linux](linux.md) | Unattended security updates and weekly APT maintenance |
| [Windows](windows.md) | PowerShell and Windows Update Agent |
| [Guest orchestration](orchestration.md) | Python and QEMU Guest Agent |

## Automated maintenance workflow

![Automated maintenance workflow](diagrams/automated-workflow.webp)

A weekly systemd timer starts the Python orchestrator. It checks VM identity and power state, skips running guests, starts idle guests one at a time, applies OS-specific updates, validates recovery and shuts them down gracefully. Failed checks abort the queue without a forced shutdown.

## Maintenance schedule

![Weekly maintenance schedule](diagrams/weekly-schedule.svg)

DFIR01 remains manual to preserve the forensic environment. Wazuh stack upgrades, Docker images and OPNsense major upgrades follow separate maintenance policies.

## Result

- Central patch visibility for seven Windows and Linux endpoints.
- Scheduled maintenance across the hypervisor, firewall and guest operating systems.
- Controlled reboot, health validation and shutdown for on-demand guests.

![PatchMon dashboard](../../screenshots/vulnerability-management/09-seven-hosts.png)

Recurring schedules are configured; long-term unattended operation has not yet been established.
