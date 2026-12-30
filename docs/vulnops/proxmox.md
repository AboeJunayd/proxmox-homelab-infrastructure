# Proxmox host maintenance

[Vulnerability Operations](README.md) · [Test results](validation.md)

I run the firewall, domain controller and monitoring stack on one Proxmox VE host. A host reboot interrupts all of them. I therefore check the proposed changes before shutting down a single guest. The host reaches its package repositories through the upstream network even while the virtual firewall is offline. I verified that path during the update.

## Execution

I combined my shutdown and update routines in [`homelab-maintenance.sh`](../../scripts/vulnops/proxmox/homelab-maintenance.sh), deployed under `/root`. The source preserves the active script with normalized whitespace. It requires root, Proxmox tools and a separate DC01 guard for updates. It can stop every guest and power off the host.

| Mode | Scope |
|---|---|
| `--check` | Report host health and list VMs and containers |
| `--shutdown` | Shut down guests gracefully, then power down the host |
| `--test-cycle` | Exercise guest shutdown and startup without installing packages |
| `--update` | Plan and install the host upgrade, then reboot |
| `--postboot` | Check host services, expected guests and agent responses |

The [systemd timer](../../scripts/vulnops/proxmox/systemd/homelab-maintenance.timer) triggers [`homelab-maintenance.service`](../../scripts/vulnops/proxmox/systemd/homelab-maintenance.service) on Wednesdays at **04:00 Europe/Amsterdam**. I set `Persistent=false` so a missed window cannot start a disruptive upgrade when I next switch on the lab. I record output in the journal and `/var/log/homelab-maintenance.log`.

1. Take the lock, check host services, require a clean `dpkg --audit` and verify that `pve-guests.service` is enabled. Refresh APT with strict error handling and simulate `dist-upgrade`. I reject planned removals. With no `Inst` or `Conf` actions, I leave the guests running.
2. Run the DC01 guard immediately before `stop_guests`. I use `pvenode stopall --force-stop 0` and check the status columns of both `qm list` and `pct list`. If this phase fails, the update path attempts `pvenode startall` for autostart guests and exits.
3. Install packages with `--no-remove` and `--force-confold` and check the host again. The recorded checks include filesystem capacity, storage availability, `pveproxy`, `pvedaemon`, `pvestatd` and `pve-cluster`.
4. Reboot the host. Proxmox applies the native startup order. The separate [`homelab-postboot.service`](../../scripts/vulnops/proxmox/systemd/homelab-postboot.service) runs after `pve-guests.service` with a 15-minute timeout. For each VM with `onboot: 1` I require `running`. Where the agent is enabled, I allow six ping attempts with a ten-second timeout and ten-second waits.

## DC01 maintenance guard

I added [`dc01-maintenance-guard.sh`](../../scripts/vulnops/proxmox/dc01-maintenance-guard.sh) after the first successful host upgrade. A Tuesday Windows job could still be active on Wednesday, even with separate windows. A nonzero guard result cancels the update before guest shutdown. Only `--update` calls this guard. The separate `--shutdown` and `--test-cycle` modes can still interrupt DC01.

The guard gives `qm guest exec 102` an outer timeout of 60 seconds. Inside Windows it checks the computer name, rejects a leftover `maintenance-state.json` file and accepts only `Ready` or `Disabled` for the three maintenance tasks. It also checks the Windows Update installer's `IsBusy` flag and `RebootRequired`.

The host accepts only a completed guest process, exit code zero and the exact trimmed response `MAINTENANCE_SAFE`. This checks whether the DC is idle at that moment. It does not lock Windows Update or establish that a disabled task will run. I verified the call site and the positive response.

```text
[OK] DC01 safe for planned host maintenance.
```

I did not capture a blocked run with a busy DC or a full host upgrade after integrating the guard. The earlier reboot test therefore cannot establish either behavior.

## Failure boundaries

I check four named services explicitly. I print disk usage, storage status and failed units for inspection. The script does not enforce free-space thresholds or parse those reports for unhealthy entries. The post-boot loop covers QEMU VMs. It does not validate container recovery.

If the actual package installation or a subsequent service check fails after shutdown, the script can exit with the guests still off. The attempted restart on a shutdown failure does not cover this later path. I retain console access for intervention. The host script and the Python orchestrator also take different locks. Separate calendar windows reduce overlap, but concurrent manual launches are possible.

## Startup dependencies

| Order | Guest | Delay | Dependency |
|---:|---|---:|---|
| 1 | 101 · opnsense-fw | 30 s | Routing and gateway services |
| 2 | 102 · DC01 | 60 s | AD DS and domain DNS |
| 3 | 100 · ubuntu-mgmt | 10 s | Management workstation |
| 4 | 106 · wazuh01 | 30 s | Monitoring |
| 5 | 109 · patchmon01 | 30 s | Patch inventory |

I leave the other five VMs out of autostart. The delays sequence VM starts. The post-boot test establishes agent reachability, while each application needs its own functional check.

## Why shutdown and locking failed

**Guest shutdown.** Proxmox task logs for ubuntu-mgmt and opnsense-fw showed `VM quit/powerdown failed - got timeout`. I checked the VM settings and guest services, installed the Ubuntu agent and enabled the OPNsense `os-qemu-guest-agent` plugin after updating the firewall. I repeated individual and collective shutdowns without forced stops. During the live update, VM 106 also logged a `guest-ping` timeout. It reached `stopped`, and a later ping and the five-guest check passed. I cannot infer the precise cause of that transient timeout from the journal.

**A lock that outlived its owner.** A completed `--test-cycle` left the next service reporting `Maintenance already running`. I traced the open descriptor with `fuser`, `lslocks` and `ps`. A QEMU process had inherited the lock during VM startup. With [`flock --close`](https://www.man7.org/linux/man-pages/man1/flock.1.html), the wrapper holds the lock while the command runs and the launched processes no longer inherit the descriptor. Two consecutive regression cycles completed and `fuser` showed no remaining holder.

The [30 December test results](validation.md#proxmox) separate the guest cycle, live package installation and later post-boot service test.
