# OPNsense Maintenance Automation — 2026-12-30

## Overview

To keep the homelab firewall up to date without manual intervention, I configured a weekly firmware maintenance task using the native OPNsense cron scheduler. Firewall maintenance is scheduled independently of Proxmox maintenance to avoid overlapping infrastructure changes.

## Configuration

Under **System → Settings → Cron**, I enabled the `Automatic firmware update` command with the following schedule:

| Setting | Value |
|---|---|
| Schedule | Every Sunday at 03:00 (firewall local time) |
| Cron expression | `0 3 * * 0` |
| Command | Automatic firmware update |
| Description | Weekly firmware maintenance |

![OPNsense weekly firmware maintenance cron configuration](images/opnsense-weekly-firmware-cron.webp)

## Maintenance Policy

- Minor firmware updates are automated; major upgrades remain manual.
- Proxmox maintenance runs separately on Wednesday at 04:00.
- The firewall schedule is configured and enabled; the first scheduled execution and subsequent service recovery remain to be validated.

## Reference

- [OPNsense documentation — Cron](https://docs.opnsense.org/manual/settingsmenu.html#cron)
