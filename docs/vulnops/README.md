# Vulnerability Operations

[Homelab](../../README.md) · [Automation scripts](../../scripts/vulnops/README.md)

As my homelab grew, checking every system manually for missing patches became impractical. I deployed PatchMon for centralized visibility and built automated maintenance around native operating system tools.

## Result

- Centralized patch inventory for seven Windows and Linux endpoints.
- Scheduled maintenance for Proxmox, OPNsense, Linux and Windows.
- Automated startup, patching, controlled reboots and health checks for idle VMs.
- Separate maintenance windows for critical infrastructure.

![PatchMon dashboard](../../screenshots/vulnerability-management/09-seven-hosts.png)

## Implementation

| Component | Approach |
|---|---|
| [PatchMon](patchmon.md) | Central inventory, Docker and internal TLS |
| [Proxmox](proxmox.md) | Bash and systemd |
| [OPNsense](opnsense.md) | Native firmware scheduler |
| [Linux](linux.md) | APT and unattended-upgrades |
| [Windows](windows.md) | PowerShell and Windows Update Agent |
| [Guest orchestration](orchestration.md) | Python and QEMU Guest Agent |

## Maintenance schedule

![Weekly maintenance schedule](diagrams/weekly-schedule.svg)

DFIR01 remains manual to avoid changing the forensic environment during investigations. The recurring schedules are configured; long-term unattended operation is not yet established.
