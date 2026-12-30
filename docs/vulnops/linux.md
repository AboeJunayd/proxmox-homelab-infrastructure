# Linux maintenance

[Overview](README.md) · [Bash script](../../scripts/vulnops/linux/guest-os-patch.sh)

Permanent Linux guests receive daily security updates through unattended-upgrades, with automatic reboots disabled. Weekly systemd maintenance handles broader package upgrades and controlled restarts.

| Guest | Weekly window |
|---|---|
| ubuntu-mgmt | Tuesday 03:00 |
| wazuh01 | Thursday 03:00 |
| patchmon01 | Friday 03:00 |

The workflow checks package consistency and respects the reboot window. On wazuh01, I hold `wazuh-manager`, `wazuh-indexer`, `wazuh-dashboard` and `filebeat` so monitoring-stack upgrades receive separate review. On patchmon01, OS maintenance includes Docker runtime packages; Compose image upgrades are managed separately.
