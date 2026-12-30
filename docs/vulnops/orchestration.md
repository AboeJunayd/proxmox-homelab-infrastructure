# Guest orchestration

[Overview](README.md) · [Python source](../../scripts/vulnops/proxmox/guest-maintenance.py)

I maintain Web01, Kali and both Windows workstations sequentially. The orchestrator uses a host lock, asynchronous QEMU Guest Agent execution, JSON exit codes and bounded guest-operation timeouts.

| Profile | Maintenance |
|---|---|
| Ubuntu | APT upgrade with new dependencies |
| Kali | Distribution upgrade without package removals |
| Windows | PowerShell with approved Windows Update classifications |

Linux boot IDs and Windows last boot timestamps confirm a requested reboot. Post-maintenance checks cover package state, services or workstation domain health; Windows also requires an audit with zero approved updates.

I added a 60-second settling period after a Windows guest-agent call failed following reboot. A separate transient AD secure-channel failure passed on retry; no trust repair was established.
