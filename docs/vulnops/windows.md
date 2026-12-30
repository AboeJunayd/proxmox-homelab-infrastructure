# Windows maintenance

[Overview](README.md) · [PowerShell worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1)

Windows maintenance uses PowerShell and the native Windows Update Agent API. Approved security and critical updates are installed; previews and interactive updates are excluded.

DC01 has its own local scheduled maintenance and daily audit, with AD and DNS checks. The two Windows 11 clients are maintained through Proxmox guest orchestration.

![DC01 update inventory](../../screenshots/vulnerability-management/dc01-pre-install-audit.webp)

The DC01 local scripts are not included in the source export.
