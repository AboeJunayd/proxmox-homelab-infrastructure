# Maintenance source files

[Vulnerability Operations](../../docs/vulnops/README.md) · [Test record](../../docs/vulnops/validation.md)

I collected these files from the installed hosts on 30 December 2026. I normalized pasted whitespace and removed terminal prompts and repeated output. I kept the original logic, including the lab VM names, IDs, test domain, filesystem paths and service dependencies. These are review copies for this lab. File permissions and task credentials are outside the export.

> **Operational impact.** The host script can shut down every guest and power off the server. The Python option `--test-reboot` still performs package installation. The Windows worker can accept license terms and install approved updates without prompting. I keep secrets, enrollment commands and runtime logs out of the repository.

## Proxmox node

| Source | Installed location or role |
|---|---|
| [homelab-maintenance.sh](proxmox/homelab-maintenance.sh) | `/root/`, host lifecycle and package maintenance |
| [dc01-maintenance-guard.sh](proxmox/dc01-maintenance-guard.sh) | `/usr/local/sbin/`, reads DC01 state before the host update path stops guests |
| [guest-maintenance.py](proxmox/guest-maintenance.py) | `/usr/local/sbin/`, sequential on-demand VM orchestration |
| [windows-guest-patch.ps1](proxmox/windows-guest-patch.ps1) | `/usr/local/sbin/`, loaded by Python and executed inside each Windows client |

The Windows worker resides on Proxmox. It targets the two domain members. DC01 uses separate local PowerShell scripts. I document their [observed behavior and task design](../../docs/vulnops/windows.md) separately because I have no final source export for those two files here.

| systemd job | Trigger | Service |
|---|---|---|
| Host update | [Wednesday timer](proxmox/systemd/homelab-maintenance.timer) | [Host service](proxmox/systemd/homelab-maintenance.service) |
| Host validation | After native Proxmox guest startup | [Post-boot service](proxmox/systemd/homelab-postboot.service) |
| On-demand guests | [Saturday timer](proxmox/systemd/guest-maintenance.timer) | [Guest service](proxmox/systemd/guest-maintenance.service) |

## Permanent Linux guests

The [weekly Bash script](linux/guest-os-patch.sh) uses the day and hour supplied by the service. I included the [service](linux/ubuntu-mgmt/guest-os-patch.service) and [timer](linux/ubuntu-mgmt/guest-os-patch.timer) from **ubuntu-mgmt**. They use that guest's local time zone. The [other two guests](../../docs/vulnops/linux.md) run on separate days. I have not substituted edited copies of these units for their installed files.
