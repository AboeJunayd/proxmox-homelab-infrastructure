# Automated guest maintenance

[Overview](README.md) · [Python orchestrator](../../scripts/vulnops/proxmox/guest-maintenance.py)

Every Saturday at 03:00, Proxmox starts and maintains idle guests sequentially: Web01, Kali and both Windows 11 clients.

1. Verify VM identity and power state; skip running VMs.
2. Start the guest and perform health checks.
3. Install approved updates and reboot if required.
4. Validate recovery and gracefully shut down the guest.

Failed checks abort maintenance without forcing the VM off. DFIR01 is excluded from automation.
