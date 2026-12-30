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

## Automated Maintenance Workflow
![Automated maintenance workflow](diagrams/automated-workflow.webp)

A weekly systemd timer triggers the Python orchestrator on Proxmox. It processes idle VMs sequentially through the QEMU Guest Agent.

- **Pre-check:** verify VM identity and state; skip running VMs to avoid interrupting active sessions.
- **Patch:** start the VM, check its health and install approved updates using native OS tools.
- **Recovery:** perform a controlled reboot when required and validate service and package health.
- **Completion:** gracefully shut down the VM and continue to the next guest. If a check fails, abort without forcing the affected VM off.

[Orchestration details](orchestration.md) · [Python source](../../scripts/vulnops/proxmox/guest-maintenance.py)

## Troubleshooting

| Issue | Investigation and resolution |
|---|---|
| Guest shutdown timeouts | Checked Proxmox task logs and enabled the guest agents on Ubuntu and OPNsense; repeated graceful shutdowns without forced stops. |
| Proxmox lock inheritance | Traced the inherited file descriptor with `fuser`, `lslocks` and `ps`; used `flock --close` to prevent QEMU from retaining the maintenance lock. |
| Windows Update TLS failure | Reproduced the Schannel revocation error with curl; firewall logs showed blocked HTTP traffic. Allowed TCP 80/443 after private-network restrictions without disabling certificate validation. |
| Windows reboot stabilization | A guest-agent call failed after a confirmed reboot. Added a 60-second settling period and repeated readiness checks. |
| AD secure channel | A workstation's initial secure-channel check failed but a subsequent check passed. Retained the retry and fail-closed health check rather than assuming trust repair. |

## Maintenance schedule

![Weekly maintenance schedule](diagrams/weekly-schedule.svg)

## Maintenance boundaries

- DFIR01 remains manual to preserve the forensic environment during investigations.
- [Wazuh stack upgrades and Docker images](linux.md) follow separate release cycles.
- [OPNsense major upgrades](opnsense.md) require manual supervision.

The recurring schedules are configured; long-term unattended operation is not yet established.
