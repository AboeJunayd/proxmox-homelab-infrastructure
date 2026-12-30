# Proxmox maintenance

[Overview](README.md) · [Host script](../../scripts/vulnops/proxmox/homelab-maintenance.sh) · [DC01 guard](../../scripts/vulnops/proxmox/dc01-maintenance-guard.sh)

The weekly systemd service checks host and package health, simulates the upgrade and rejects planned removals. When updates are required, it checks DC01 readiness, gracefully stops guests, installs packages and reboots the host.

Proxmox startup ordering restores autostart guests, followed by service and guest-agent checks. Missed maintenance windows are not replayed.

## Troubleshooting

| Issue | Resolution |
|---|---|
| Guest shutdown timeouts | Enabled the guest agents on Ubuntu and OPNsense; repeated graceful shutdowns without forced stops. |
| Lock retained by QEMU | Traced inherited file descriptors with `fuser`, `lslocks` and `ps`; used `flock --close` to prevent inheritance. |

The DC01 guard is a preflight check, not a shared lock with Windows Update. Installation failure after guest shutdown may require manual recovery.
