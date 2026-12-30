# Proxmox Maintenance Automation

Implementation date: 29–30 December 2026

## 1. Overview

As my homelab expanded to ten virtual machines, maintaining the underlying Proxmox infrastructure became increasingly time-consuming.

The existing maintenance process required manual intervention to shut down virtual machines, update the hypervisor, reboot the physical host and verify workload recovery.

I designed and implemented an automated maintenance workflow using Bash, systemd and native Proxmox guest management functionality.

The objective was to reduce manual administration while maintaining controlled shutdowns, predictable startup behaviour and appropriate failure handling.

## 2. Troubleshooting Guest Shutdowns

Before implementing unattended maintenance, I investigated recurring shutdown failures affecting two virtual machines:

- ubuntu-mgmt (VM 100)
- opnsense-fw (VM 101)

Both machines experienced shutdown timeouts when managed through Proxmox.

The Proxmox task logs reported:

`TASK ERROR: VM quit/powerdown failed - got timeout`

To address this, I installed and configured the QEMU Guest Agent inside both guest operating systems.

For Ubuntu, the native `qemu-guest-agent` package was installed. For OPNsense, the firmware was updated and the `os-qemu-guest-agent` plugin was installed and enabled.

An additional Guest Agent availability issue was identified and resolved on the Wazuh server.

Individual and collective graceful shutdown tests were subsequently completed successfully without requiring forced shutdowns.

## 3. Virtual Machine Startup Configuration

To prevent unnecessary resource consumption and maintain service dependencies, five virtual machines were configured for automatic startup.

| Startup order | VM ID | Workload | Startup delay |
|---|---|---|---|
| 1 | 101 | OPNsense | 30 seconds |
| 2 | 102 | Active Directory | 60 seconds |
| 3 | 100 | Ubuntu Management | 10 seconds |
| 4 | 106 | Wazuh | 30 seconds |
| 5 | 109 | PatchMon | 30 seconds |

The remaining five virtual machines are excluded from automatic startup and are started when required.

Native Proxmox startup configuration is used rather than hardcoding VM identifiers into the maintenance script.

## 4. Maintenance Script

The existing shutdown and update scripts were consolidated into a single maintenance script:

`/root/homelab-maintenance.sh`

The script supports five operational modes:

| Argument | Function |
|---|---|
| `--check` | Hypervisor health checks |
| `--shutdown` | Graceful guest and host shutdown |
| `--test-cycle` | Guest shutdown and startup without installing updates |
| `--update` | Automated hypervisor maintenance |
| `--postboot` | Hypervisor and guest availability validation |

The automated maintenance workflow performs the following operations:

1. Validate hypervisor health and package management status.
2. Refresh package repositories.
3. Simulate the package upgrade.
4. Abort if unexpected package removals are required.
5. Gracefully shut down running virtual machines.
6. Verify that all virtual machines and containers are stopped.
7. Install available package updates.
8. Perform hypervisor health checks.
9. Reboot the physical host.
10. Restore permanent workloads through native Proxmox autostart.
11. Validate host services, guest availability and QEMU Guest Agent communication.

If no package updates are available, the maintenance process completes without shutting down the virtual machines or rebooting the host.

Automatic package removal is deliberately excluded from the workflow.

## 5. Concurrency Control and Troubleshooting

During integration testing, a problem was identified in the initial file-lock implementation.

The maintenance script used `flock` to prevent concurrent maintenance operations. However, the lock file descriptor was inherited by QEMU processes during VM startup.

As a result, subsequent maintenance operations were incorrectly blocked even though the previous maintenance process had completed.

The issue was investigated using:

- `fuser`
- `lslocks`
- `ps`

The lock implementation was redesigned using `flock --close`, preventing child processes from inheriting the maintenance lock.

Two consecutive shutdown and startup regression tests confirmed that the lock was released correctly after execution.

## 6. Systemd Automation

Three systemd units were implemented.

| Unit | Purpose |
|---|---|
| homelab-maintenance.service | Executes automated maintenance |
| homelab-maintenance.timer | Schedules weekly maintenance |
| homelab-postboot.service | Validates infrastructure after host startup |

The maintenance timer is configured to run every Wednesday at 04:00, Europe/Amsterdam time.

Missed maintenance windows are not executed immediately after a subsequent host startup. This prevents unexpected maintenance from interrupting active homelab sessions.

The post-boot service is ordered after the native Proxmox guest startup service.

Maintenance output is recorded in:

- `/var/log/homelab-maintenance.log`
- The systemd journal

## 7. Validation Results

A complete maintenance cycle was executed against the live homelab.

| Validation | Result |
|---|---|
| Graceful guest shutdown | Successful |
| Guest startup sequence | Successful |
| Internet connectivity with OPNsense offline | Successful |
| Maintenance lock regression tests | Successful |
| Package upgrades | 3 |
| Newly installed packages | 1 |
| Removed packages | 0 |
| Previous kernel | 7.0.14-36-pve |
| Updated kernel | 7.0.14-37-pve |
| Automatic host reboot | Successful |
| Automatic guest startup | 5/5 |
| Guest Agent availability | 5/5 |
| Failed systemd units | 0 |

The maintenance timer was enabled and its next scheduled execution was verified.

## 8. Validation Boundaries

The complete maintenance workflow was manually triggered and successfully validated. The post-boot systemd service was also tested independently.

The first scheduled maintenance execution remains to be validated.

Guest validation currently covers VM availability and QEMU Guest Agent communication, rather than application-level functionality.

External failure notifications and guest operating system patch automation are managed separately from the hypervisor maintenance workflow.
