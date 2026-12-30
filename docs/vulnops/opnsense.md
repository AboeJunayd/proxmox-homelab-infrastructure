# OPNsense firmware maintenance

[Vulnerability Operations](README.md) · [Firewall policy](../infrastructure/firewall-configuration.md)

I keep firewall firmware maintenance in OPNsense. The Proxmox job can stop and restart the firewall VM, but only the firewall's own scheduler manages its firmware. I use a separate Sunday window so I can investigate a routing or DNS failure independently of a Wednesday host upgrade.

## Native cron job

In **System → Settings → Cron**, I enabled `Automatic firmware update` with the description `Weekly firmware maintenance`. I left the parameters empty. The expression `0 3 * * 0` means Sunday at **03:00 Europe/Amsterdam** on the firewall clock.

![OPNsense cron editor showing the enabled firmware update job at minute 0, hour 3 and weekday 0](../../screenshots/vulnerability-management/opnsense-weekly-firmware-cron.webp)

I use this job for minor updates within the installed release. I reserve major upgrades for a supervised change because the firewall supplies routing, DHCP and DNS to the lab.

I confirmed the time zone separately in the firewall settings. The screenshot records the enabled job. I have yet to observe the scheduled firmware run and verify service recovery. I tested guest shutdown and startup separately during [host maintenance](proxmox.md).

[OPNsense cron settings](https://docs.opnsense.org/manual/settingsmenu.html#cron) · [Firmware updates and upgrades](https://docs.opnsense.org/manual/updates.html)
