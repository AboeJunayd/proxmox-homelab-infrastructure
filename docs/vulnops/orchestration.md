# On-demand guest orchestration

[Vulnerability Operations](README.md) · [Windows policy](windows.md) · [Run evidence](validation.md#on-demand-guests)

Keeping four occasional workloads online for patching would consume resources between lab sessions. I run [`guest-maintenance.py`](../../scripts/vulnops/proxmox/guest-maintenance.py) on Proxmox and let it start one stopped guest at a time. This also lets me maintain Kali without opening a management connection from the lab into the research VLAN.

![Automated maintenance workflow for on-demand VMs. The orchestrator checks identity and state, runs a guest process, validates its result, verifies any reboot and shuts down only a guest it started. Failed checks abort without a forced stop.](diagrams/automated-workflow.svg)

## Which VMs the job owns

[`guest-maintenance.timer`](../../scripts/vulnops/proxmox/systemd/guest-maintenance.timer) triggers [`guest-maintenance.service`](../../scripts/vulnops/proxmox/systemd/guest-maintenance.service) on Saturday at **03:00 Europe/Amsterdam** with `Persistent=false`. The service runs the Python program directly. I check the VM ID against the expected name and inspect the power state before starting it. A mismatch is an error. A VM already running belongs to the active lab session and is skipped.

| Order | Guest | Update path | Evidence of recovery |
|---:|---|---|---|
| 1 | 105 · ubuntu-web01 | Ubuntu package upgrade and reboot marker | Nginx, Wazuh agent, PatchMon agent, QEMU agent and package state |
| 2 | 107 · kali01 | Rolling distribution upgrade with removal protection | Package consistency, guest agent and a new boot ID when required |
| 3 | 103 · WIN11-01 | PowerShell and WUA | Guest readiness, domain secure channel and follow-up audit |
| 4 | 104 · WIN11-02 | Same Windows profile | Same checks on a second machine with updates pending |

**DFIR01 (108) stays manual.** I keep this forensic workstation, its analysis tools and its separate evidence disk outside the automated start, patch and reboot sequence. I choose when to change the tools and operating system so updates and reboots happen outside active investigations.

> **Test mode still installs updates.** I can select a single guest with `--vm`. The `--test-reboot` switch forces the restart path even when installation requires no reboot. It still runs the normal install step.

The five permanent guests use their own maintenance policies. The skip rule above applies only to the on-demand job. A [physical host upgrade](proxmox.md) must still shut down running guests.

## From guest process to verified result

I take a nonblocking `fcntl.flock` on `guest-maintenance.lock` before touching any VM. In a contention test, a second invocation returned `1` while VM 105 stayed off. The systemd service has `TimeoutStartSec=infinity`, so the complete queue has no service-level deadline. I use separate deadlines for each phase. A timeout ends the wait on the host. A process already dispatched inside the guest may still be running.

| Configured wait | Linux | Windows |
|---|---:|---:|
| Boot identity | 180 s | 900 s |
| Health check retry window | 120 s | 300 s |
| Package operation | 2,700 s | 7,200 s per install or audit |
| Graceful shutdown request | 120 s | 600 s |
| Host-side shutdown command | 150 s | 630 s |

The retry loops check their deadlines between calls. A command in progress can extend elapsed time beyond a retry window.

1. **Start and identify.** I wait for the QEMU Guest Agent and check guest health. On Web01, enabling the Proxmox agent option initially left `qm agent 105 ping` returning 255. A later ping returned zero. A running VM alone was insufficient.
2. **Submit and poll.** `qm guest exec` with `--synchronous 0` returns a PID. I poll `qm guest exec-status` every three seconds and log progress about once a minute. Asynchronous execution lets me follow a long-running update while keeping the VM queue sequential.
3. **Parse the JSON.** `exited: 0` means the process is still running. Once it exits, I check the guest exit code, output truncation and the profile's reboot signal. A successful host command alone does not establish a successful guest operation.
4. **Verify the restart.** If the profile requests a reboot, I compare the previous boot identifier with the new one. On Linux I read `/proc/sys/kernel/random/boot_id`. For Windows I compare UTC ticks from `Win32_OperatingSystem.LastBootUpTime` across a controlled shutdown and start. I wait for health checks before proceeding.
5. **Release the VM.** I verify Linux service and package consistency or require a clean Windows audit. I then request a graceful shutdown with forced stopping disabled. I check for `stopped` before moving on. An error aborts the cycle without forcibly powering off the guest. The operator may need to inspect a guest left running.

## Linux reboot decisions

On Ubuntu I allow new dependencies with `upgrade --with-new-pkgs` and use the reboot marker. On Kali I run `dist-upgrade` and also request a restart when the hash of the sorted `dpkg-query -W` inventory changes. Both profiles use `--no-remove`, a guest-local lock and a 300-second dpkg lock timeout.

I check `apt-get check` and `dpkg --audit`, retain the log in the guest and return up to 8 KiB of new log output followed by a required `REBOOT_REQUIRED=YES` or `NO` result. For a restart, a transient systemd timer delays the reboot by five seconds. I then require a running system, active profile services, no failed units and a clean package audit. I do not run a second Linux upgrade simulation here. The initial standalone transaction and the subsequent two-guest cycle are [separate measurements](validation.md#on-demand-guests).

## Windows recovery

I read the [client PowerShell worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1) from the Proxmox node and pass the requested mode and expected computer name through the agent. I validate machine identity and domain membership, secure channel, QEMU-GA, WinDefend, a healthy system volume with at least 15 GiB free, an idle installer and a clear reboot state.

The install can return `0` or `3010`. The latter requests a restart. The follow-up audit must exit zero with exactly one `Approved updates: 0` line. A missing or duplicate line stops the queue.

On WIN11-01 the first installation succeeded and the boot ID changed. The next guest command failed with `QEMU guest agent is not running`. I added a 60-second stabilization interval and repeated the readiness check before auditing again. The retry exercised the reboot path with zero updates left.

On WIN11-02 the first [`Test-ComputerSecureChannel`](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/test-computersecurechannel) check failed. The subsequent health check passed and the job continued. I recorded a transient failure. The evidence does not establish a broken machine trust or a trust repair.

[QEMU Guest Agent protocol](https://www.qemu.org/docs/master/interop/qemu-ga-ref.html)
