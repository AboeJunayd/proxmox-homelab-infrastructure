# Maintenance source files

[Vulnerability Operations](../../docs/vulnops/README.md)

I collected these files from the installed hosts on 30 December 2026. I normalized pasted whitespace and removed terminal prompts and repeated output. I kept the original logic, including the lab VM names, IDs, test domain, filesystem paths and service dependencies. These are review copies for this lab. File permissions and task credentials are outside the export.

> **Operational impact.** The host script can shut down every guest and power off the server. The Python option `--test-reboot` still performs package installation. The Windows worker can accept license terms and install approved updates without prompting. I keep secrets, enrollment commands and runtime logs out of the repository.

## Proxmox node

| Source | Installed location or role |
|---|---|
| [homelab-maintenance.sh](proxmox/homelab-maintenance.sh) | `/root/`, host lifecycle and package maintenance |
| [dc01-maintenance-guard.sh](proxmox/dc01-maintenance-guard.sh) | `/usr/local/sbin/`, reads DC01 state before the host update path stops guests |
| [guest-maintenance.py](proxmox/guest-maintenance.py) | `/usr/local/sbin/`, sequential on-demand VM orchestration |
| [windows-guest-patch.ps1](proxmox/windows-guest-patch.ps1) | `/usr/local/sbin/`, loaded by Python and executed inside each Windows client |

The Windows worker resides on Proxmox. It targets the two domain members. DC01 uses separate local PowerShell scripts and scheduled tasks (see below).

| systemd job | Trigger | Service |
|---|---|---|
| Host update | [Wednesday timer](proxmox/systemd/homelab-maintenance.timer) | [Host service](proxmox/systemd/homelab-maintenance.service) |
| Host validation | After native Proxmox guest startup | [Post-boot service](proxmox/systemd/homelab-postboot.service) |
| On-demand guests | [Saturday timer](proxmox/systemd/guest-maintenance.timer) | [Guest service](proxmox/systemd/guest-maintenance.service) |

## Permanent Linux guests

The [weekly Bash script](linux/guest-os-patch.sh) is shared by all three guests. Each host has its own installed service and timer.

| Guest | Weekly window | Source |
|---|---|---|
| ubuntu-mgmt | Tuesday 03:00 (guest local time) | [Service](linux/ubuntu-mgmt/guest-os-patch.service) · [Timer](linux/ubuntu-mgmt/guest-os-patch.timer) |
| wazuh01 | Thursday 03:00 (Europe/Amsterdam) | [Service](linux/wazuh01/guest-os-patch.service) · [Timer](linux/wazuh01/guest-os-patch.timer) |
| patchmon01 | Friday 03:00 (Europe/Amsterdam) | [Service](linux/patchmon01/guest-os-patch.service) · [Timer](linux/patchmon01/guest-os-patch.timer) |

## Domain controller (DC01)

- [Maintenance controller](windows/dc01/Invoke-DCMaintenance.ps1): maintenance state, DNS health and reboot coordination.
- [Windows Update worker](windows/dc01/Invoke-WindowsPatch.ps1): AD health checks, update selection and installation.

Scheduled tasks run as SYSTEM: [Daily](windows/dc01/Homelab-DC01-Daily.xml), [Weekly](windows/dc01/Homelab-DC01-Weekly.xml) and [PostBoot](windows/dc01/Homelab-DC01-PostBoot.xml). The XML exports are stored as UTF-8 rather than UTF-16 for readability; their settings are unchanged.
