# Windows maintenance

[Overview](README.md) · [Windows client worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1)

Windows maintenance uses PowerShell and the native Windows Update Agent API. Approved security and critical updates are installed; previews and interactive updates are excluded.

DC01 has a dedicated [maintenance controller](../../scripts/vulnops/windows/dc01/Invoke-DCMaintenance.ps1) and [Windows Update worker](../../scripts/vulnops/windows/dc01/Invoke-WindowsPatch.ps1). Three SYSTEM tasks handle daily Defender updates and audits, Tuesday evening patching, and post-boot AD/DNS validation. The two Windows 11 clients are maintained through Proxmox guest orchestration.

![DC01 update inventory](../../screenshots/vulnerability-management/dc01-pre-install-audit.webp)

