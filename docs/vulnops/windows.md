# Windows maintenance

[Overview](README.md) · [Client worker](../../scripts/vulnops/proxmox/windows-guest-patch.ps1)

I use PowerShell and the Windows Update Agent API to install approved security, critical and rollup updates. Previews and interactive updates are excluded.

DC01 uses a local [controller](../../scripts/vulnops/windows/dc01/Invoke-DCMaintenance.ps1) and [update worker](../../scripts/vulnops/windows/dc01/Invoke-WindowsPatch.ps1). SYSTEM tasks run daily Defender updates and audits, weekly OS maintenance and post-boot AD/DNS checks. The Windows clients are maintained by Proxmox.

![DC01 update inventory](../../screenshots/vulnerability-management/dc01-pre-install-audit.webp)

## Design decisions

- **TLS:** Windows Update failed during certificate revocation checks. Curl and Schannel diagnostics, together with OPNsense logs, identified the blocked HTTP path. I permitted TCP 80/443 after private-network restrictions without disabling certificate validation.
- **Backup:** Before the first DC01 installation, I created a VM backup and a Windows System State backup. The VM archive passed `vma verify` and SHA-256 verification; Windows reported successful system state backup completion. No isolated restore or AD recovery test was performed.
