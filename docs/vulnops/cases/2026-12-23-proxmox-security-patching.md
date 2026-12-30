# Proxmox security patching · 23 December 2026

[Vulnerability Operations](../README.md) · [Later host automation](../proxmox.md)

I upgraded the hypervisor from Proxmox VE 9.2 to 9.3 following advisories affecting console components and authentication. I installed the package and kernel updates, then performed a controlled reboot to load the new kernel.

I checked the installed packages and active kernel, regained management access and confirmed that the configured VMs started. No systemd units had failed and APT reported no additional upgrades.

This was the earlier manual maintenance record. I did not verify every workload at application level or establish the status of every advisory. The [30 December test](../validation.md#proxmox) covers a separate kernel update and the automated reboot path.

[Proxmox security advisories](https://forum.proxmox.com/threads/proxmox-virtual-environment-security-advisories.149331/) · [CVE-2026-157312](https://security-tracker.debian.org/tracker/CVE-2026-157312)
