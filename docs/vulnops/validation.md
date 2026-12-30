# Maintenance validation

[Vulnerability Operations](README.md) · [Infrastructure baseline](../infrastructure/validation.md)

**Evidence through 30 December 2026.** I classify each test by its trigger and the last result I could verify. A manually started workflow can complete automated steps. It cannot prove the recurring timer fired.

| Scope | Trigger tested | Strongest result | Still unobserved |
|---|---|---|---|
| [PatchMon](patchmon.md) | Operator approval | Independent APT comparison on Web01 | Equivalent package-by-package coverage across the fleet |
| [Proxmox](proxmox.md) | Manual systemd launch | Automated host reboot and five autostarts | Scheduled upgrade with the later guard |
| [OPNsense](opnsense.md) | Cron configuration only | Enabled Sunday job | Firmware run and service recovery |
| [Permanent Linux](linux.md) | Manual runs and one short test timer | Package, kernel, service and container checks | Regular calendar run with automatic reboot |
| [DC01](windows.md) | Supervised installation and reboot | Four successful updates, AD and DNS restored | Weekly and startup tasks as one cycle |
| [On-demand guests](orchestration.md) | Two Linux guests together, Windows clients separately | Automated restarts, checks and graceful shutdowns | One scheduled four-guest run |

On 30 December, `systemctl list-timers --all` showed these next triggers on Proxmox. Both rows had an empty last-run field. The host reported zero failed units.

| Timer | Next start in Europe/Amsterdam | Last scheduled run |
|---|---|---|
| `guest-maintenance.timer` | Saturday 2 January 2027 at 03:00 | None recorded |
| `homelab-maintenance.timer` | Wednesday 6 January 2027 at 04:00 | None recorded |

The permanent ubuntu-mgmt timer also showed Tuesday 5 January as its next run and no entries for its regular service. My short timer test used a separate unit.

## PatchMon pilot

On 27 December, seven agents reported across five VLANs. On ubuntu-web01 both PatchMon and APT counted **135** outstanding packages. The [61-second pilot](cases/2026-12-27-web01-patch-pilot.md) reported 140 packages affected. APT then found zero pending, and I verified three services after a separate reboot. I did not independently classify each security update or reconcile the extra five affected packages.

## Proxmox

| Test on 30 December | Observation |
|---|---|
| Guest-only `--test-cycle` | 3 min 25 s for shutdown and startup. This measurement excludes the live host upgrade. |
| Lock regression | Two consecutive cycles completed after the descriptor fix. No remaining holder was visible in `fuser`. |
| Live `--update` via `systemd-run` | Shutdown began at 10:25:22 CET. At 10:26:00 the guests were stopped and installation began. VM 106 logged a guest-ping timeout during shutdown. |
| APT transaction | 3 upgrades, 1 new signed kernel, 0 removals and 0 held back. The upgrades included `libpve-guest-common-perl`, `proxmox-kernel-7.0` and `pve-qemu-kvm`. |
| Host recovery | Kernel `7.0.14-36-pve` → `7.0.14-37-pve`. Five of five permanent VMs autostarted. No failed systemd units were reported. |
| Independent post-boot test | About 8 s. Five VMs running and five guest agents reachable. This duration measures the check alone. |
| Guard added later | Syntax and positive check passed. The integration diff placed it before `stop_guests`. No negative guard test was captured. |

## Permanent Linux guests

| Guest | Change | What I verified |
|---|---|---|
| ubuntu-mgmt | Manual run upgraded 7 packages and installed 8 new ones. The script deferred reboot. | After I rebooted, kernel `7.3.0-23-generic` had changed to `7.3.0-27-generic`. Three agents were active, no marker remained and the simulation found zero upgrades. A temporary systemd timer later completed a no-change run. |
| wazuh01 | Manual run, zero upgrades and no reboot needed | Six services active, zero failed units and four holds. Installed versions were `4.14.12-1` for the three Wazuh components and `7.10.2-2` for Filebeat. |
| patchmon01 | Manual run, zero upgrades and no reboot needed. I tested a reboot separately. | Four containers returned, Docker and containerd were active and no units failed. I did not replace any application images. |

## On-demand guests

| Test | Result |
|---|---|
| Lock already held | The second process exited `1` without starting VM 105. |
| Web01 rehearsal | About 57 s with a test reboot and 32 s on a normal run. The boot ID changed in the reboot test. |
| Kali standalone APT transaction | 165 upgraded, 2 newly installed, 0 removed, 0 held back in this transaction. The guest process exited `0`, output was complete and the reboot marker was returned. |
| Combined Linux cycle | About 96 s of guest work. Web01 took 31 s without a reboot. Kali took 65 s including a reboot. Both VMs ended `stopped`. |
| Final service check | The default target list included 105, 107, 103 and 104. Python compilation succeeded. The Saturday timer had been enabled. A single run of all four was still pending. |

The Kali transaction returned a PID before it returned an outcome. These are selected fields from successive responses, with package output omitted.

```json
[
  {"pid": 884},
  {"exited": 0},
  {"exited": 1, "exitcode": 0, "out-truncated": 0}
]
```

## Windows

The [DC01 backup record](windows.md#dc01-before-the-first-installation) separates archive verification, Windows system state completion and the untested restore path.

| Machine | Installed updates on 30 December | Outcome |
|---|---|---|
| DC01 | KB890830, KB5007651, KB5137282, KB5143580 | All four returned `ResultCode=2` and `HRESULT=0`. I confirmed worker exit code `3010` (restart required). After the supervised restart, build `26100.34034` was active. |
| WIN11-01 | KB890830, KB5007651, KB5137299, KB5143579 | Four successful installs. The first cycle aborted during the post-reboot audit. The separate retry took about 2 min 41 s, installed zero additional updates, verified the restart and shut down gracefully. |
| WIN11-02 | KB890830, KB5007651, KB5137299, KB5143579 | Four successful installs in a 10 min 48 s cycle. A repeated secure-channel check passed. The VM rebooted, stabilized, audited zero updates and returned to `stopped`. |

**DC01 recovery.** All five selected `dcdiag` tests passed. DNS returned A, LDAP and Kerberos records. `RebootRequired` was false. The first post-reboot audit skipped one Defender intelligence update and approved zero. A separate controller validation later exited `0` with zero available. The Daily task was still running when sampled.

**Interpretation.** Windows Update and APT observations refer to the repositories, update policies and time of the check. The Windows tests exercised the native API independently of PatchMon. I did not capture a simultaneous Windows dashboard comparison or prove that every vulnerability had been remediated.
