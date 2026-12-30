# Infrastructure validation and backups

[Infrastructure](architecture.md)

## Results

- Selected AD diagnostics, domain discovery and Group Policy succeeded.
- A workstation received HTTP 200 from the DMZ web server.
- Selected private-network connections were blocked.
- Management addressing and routing persisted after reboot.
- Five Wazuh agents connected; [Sysmon ingestion](../wazuh/sysmon/README.md) was verified separately.

## Backup coverage

In November 2026, seven VM archives passed `zstd -t`, and the Proxmox configuration archive passed `gzip -t`. I also exported the OPNsense configuration. These backups predate Kali, DFIR01 and PatchMon.

I subsequently created separate [DC01 backups](../vulnops/windows.md) before patching. Archive integrity checks are not restore tests; isolated recovery has not been demonstrated.
