# Windows maintenance

[Overview](README.md) · [Windows client worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1)

Windows maintenance uses PowerShell and the native Windows Update Agent API. Approved security and critical updates are installed; previews and interactive updates are excluded.

DC01 has a dedicated [maintenance controller](../../scripts/vulnops/windows/dc01/Invoke-DCMaintenance.ps1) and [Windows Update worker](../../scripts/vulnops/windows/dc01/Invoke-WindowsPatch.ps1). Three SYSTEM tasks handle daily Defender updates and audits, Tuesday evening patching, and post-boot AD/DNS validation. The two Windows 11 clients are maintained through Proxmox guest orchestration.

![DC01 update inventory](../../screenshots/vulnerability-management/dc01-pre-install-audit.webp)

Before the first DC01 patch installation, I created a Proxmox VM backup and a separate Windows System State backup. The VM archive passed `vma verify` and SHA-256 verification; Windows reported successful system state backup completion. No isolated restore or AD recovery test was performed.
