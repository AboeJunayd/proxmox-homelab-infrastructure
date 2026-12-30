# Windows maintenance

[Vulnerability Operations](README.md) · [Guest orchestration](orchestration.md) · [Windows results](validation.md#windows)

I use PowerShell and the native [Windows Update Agent API](https://learn.microsoft.com/en-us/windows/win32/wua_sdk/using-the-windows-update-agent-api) to query each machine directly. DC01 hosts my only domain controller and AD DNS. I give it a local maintenance policy and a recovery check of its own. Proxmox starts the two Windows 11 clients only when needed.

## When zero updates was a failed scan

My first DC01 search returned `0x80072F8F`. The console also printed `Available updates: 0`. I discarded that count because the search had failed.

1. I checked the Windows clock and reproduced the TLS failure with `curl.exe`. Schannel event 36876 and `CRYPT_E_REVOCATION_OFFLINE` (`0x80092013`) pointed to an unavailable certificate revocation check.
2. OPNsense showed repeated outbound TCP 80 attempts from DC01. The existing HTTPS-only rule did not cover them. I allowed TCP 80 and 443 on the applicable internet rule after the private-network restrictions. The log alone did not identify the precise certificate endpoint.
3. The next TLS probe reached HTTP 405. That response proved the server had answered over TLS. I then repeated the actual WUA search and got **five available updates**.

I kept Windows certificate checks enabled. The earlier [internal PatchMon enrollment issue](patchmon.md#windows-certificate-checks) had a different error code and a different trust path.

## DC01 before the first installation

I wanted a VM-level copy and a separate Windows system state backup before changing the only domain controller.

| Layer | What I did | Recorded evidence |
|---|---|---|
| Proxmox | Created a stop-mode `vzdump` archive with Zstandard compression, including the OS disk, EFI and TPM state | 80 GiB processed in 89 s, archive size reported as 10.38 GB. DC01 returned to `running`. |
| Archive integrity | Streamed the decompressed VMA into `vma verify -`, checked the SHA-256 manifest and unmounted the backup target | Verification exit code `0` and checksum `OK` |
| Windows Server Backup | Added a separate 40 GiB virtual disk, prepared an NTFS backup volume and ran a [system state backup](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wbadmin-start-systemstatebackup) | Windows reported successful completion. The second virtual disk still depends on the same host. |

These checks establish that I created the backups and verified the VM archive. I did not restore a VM, recover AD or test the Windows backup in isolation. I have no evidence of an automatic fresh backup before every weekly run.

## Update selection and reboot

I separated inventory from installation in `Invoke-WindowsPatch.ps1`. In audit mode I reviewed the updates WUA offered and the subset the policy approved. The install path processed the approved set and recorded [per-update results](https://learn.microsoft.com/en-us/windows/win32/api/wuapi/ne-wuapi-operationresultcode), HRESULTs and the reboot requirement.

![DC01 PowerShell output showing the Services test passed and the four updates approved before installation](../../screenshots/vulnerability-management/dc01-pre-install-audit.webp)

*The installation audit identified four approved updates. The screenshot records selection only. The [installation results](validation.md#windows) came from the subsequent run.*

The Windows Security platform update (`KB5007651`) was eligible. I kept Defender security intelligence (`KB2267602`) on the separate daily path. After the first reboot WUA offered one intelligence update and the weekly policy approved zero. A later validation scan returned zero available.

I supervised the first restart. I checked the running build, reboot state and AD services, then ran `dcdiag` for Connectivity, Advertising, SysVolCheck, NetLogons and Services. DNS returned the controller's A record and the LDAP and Kerberos SRV records on ports 389 and 88. This tested domain service discovery on DC01. On the clients I separately checked the [machine's secure channel](orchestration.md#windows-recovery).

## Workstation selection policy

I run the [Windows client worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1) inside WIN11-01 and WIN11-02. It defaults to Audit. In Install mode I refresh Defender signatures with `Update-MpSignature` before the WUA search.

- I search for uninstalled, visible software updates with `BrowseOnly=0`. A scan must return `ResultCode=2` before I trust the count.
- I select Security Updates, Critical Updates and Update Rollups by classification ID. I also allow KB890830 and KB5007651 explicitly.
- I exclude titles matching the word `Preview`, KB2267602 and updates that can request user input. The title test depends on the English word.
- For selected updates the worker accepts any outstanding EULAs, downloads and installs without source prompts, logs individual results and returns `3010` if the aggregate installation succeeded and requires a reboot. The [orchestrator](orchestration.md#windows-recovery) owns the restart and audit.

These rules come from the client source. The DC01 results above establish which updates I selected on that server.

## Local scheduling

I separated the WUA worker from the DC01 controller, `Invoke-DCMaintenance.ps1`. The task design runs PowerShell under `SYSTEM`. I restricted the script files to Administrators and SYSTEM. The three tasks ultimately showed `Ready`.

| Task | Trigger in Europe/Amsterdam | Intended action |
|---|---|---|
| `Homelab-DC01-Daily` | Daily at 01:00 | Refresh Defender intelligence using [`Update-MpSignature`](https://learn.microsoft.com/en-us/powershell/module/defender/update-mpsignature) and run an audit |
| `Homelab-DC01-Weekly` | Every Tuesday at 22:00 | Check DC health, install approved updates and arrange a controlled reboot when required |
| `Homelab-DC01-PostBoot` | At startup | Validate recovery after a maintenance restart and audit again |

The Tuesday slot includes [Microsoft's monthly security release](https://learn.microsoft.com/en-us/windows/deployment/update/release-cycle) on the second Tuesday. It also runs on the other Tuesdays. A release must be available to WUA and pass the policy before installation.

I tested the controller's `Validate` mode manually. The last captured result immediately after I launched Daily was `267009` (`0x41301`, [task running](https://learn.microsoft.com/en-us/windows/win32/taskschd/task-scheduler-error-and-success-constants)). That sample cannot confirm a completed signature refresh. I have yet to observe the weekly trigger, automatic DC reboot and startup task as one unattended sequence. The [host guard](proxmox.md#dc01-maintenance-guard) protects the next maintenance window.
