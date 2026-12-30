# Proxmox maintenance

[Overview](README.md) · [Source files](../../scripts/vulnops/README.md)

A weekly systemd timer starts host maintenance on Wednesday at 04:00.

The [Bash script](../../scripts/vulnops/proxmox/homelab-maintenance.sh) checks package and host health, verifies DC01 readiness, gracefully stops guests, installs updates and reboots the host. Native Proxmox startup ordering restores infrastructure, followed by post-boot checks.

The [DC01 guard](../../scripts/vulnops/proxmox/dc01-maintenance-guard.sh) blocks the update path when the domain controller is not ready. Missed maintenance windows are not replayed automatically.
