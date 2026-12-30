# Permanent Linux guests

[Vulnerability Operations](README.md) · [Test results](validation.md#permanent-linux-guests)

I keep ubuntu-mgmt, wazuh01 and patchmon01 online. A local timer can reach each of them without starting a VM. I separate daily security fixes from the weekly window in which I allow a restart.

## Two update paths

**Daily security updates.** I retained `unattended-upgrades` for the allowed security origins. The distribution's APT timers include variable delays. I leave automatic reboots off in this path so a security update cannot choose its own outage.

**Weekly package maintenance.** I use [`guest-os-patch.sh`](../../scripts/vulnops/linux/guest-os-patch.sh) under `/usr/local/sbin/`. The [ubuntu-mgmt service](../../scripts/vulnops/linux/ubuntu-mgmt/guest-os-patch.service) passes the day and hour to the script. Its [timer](../../scripts/vulnops/linux/ubuntu-mgmt/guest-os-patch.timer) runs at 03:00 local time. I verified `Europe/Amsterdam` on this VM with `timedatectl`. The service has no explicit `TZ` override.

The script checks the weekday and hour before a scheduled run, acquires a nonblocking lock and refreshes APT with `--error-on=any`. I allow new dependencies with `upgrade --with-new-pkgs`, wait up to 300 seconds for the package lock and run `apt-get check`. The script rechecks the hour before rebooting. If the run finishes outside the window or I started it in manual mode, it defers a required restart.

| Guest | Weekly start | Checks specific to this workload |
|---|---|---|
| ubuntu-mgmt | Tuesday 03:00 | Kernel, QEMU, Wazuh and PatchMon agents |
| wazuh01 | Thursday 03:00 | Package holds, service health and failed units |
| patchmon01 | Friday 03:00 | Docker, containerd and four Compose containers |

I checked the calendar expression on the UTC-based Wazuh host. On wazuh01, `systemd-analyze calendar` resolved Thursday 03:00 in Amsterdam to 02:00 UTC on 31 December. The service on wazuh01 explicitly sets `TZ=Europe/Amsterdam` for the script’s hour check.

## Package boundaries

On wazuh01 I held `wazuh-manager`, `wazuh-indexer`, `wazuh-dashboard` and `filebeat`. This keeps changes to the monitoring stack together for separate review. I checked the installed and candidate versions and simulated the upgrade. A clean OS run can coexist with held software that still needs a vendor review.

On patchmon01, weekly OS maintenance includes Docker runtime packages. The Compose images have a separate release cycle. I verified the `unless-stopped` policy and recovery after a reboot. That test used the existing images.

## Time synchronization failure

On patchmon01, `timedatectl` reported an active NTP service but an unsynchronized clock. I compared the security VLAN rules with the working Wazuh path. The PatchMon rule used TCP for NTP. I corrected it to UDP 123 to the VLAN gateway, before the private-network block. The client then reported the OPNsense gateway as its server, stratum 2 and `System clock synchronized: yes`.

## How I checked the result

I compared package state and reboot markers with the running services. On ubuntu-mgmt I also triggered the script from a temporary 30-second systemd timer. It completed with zero upgrades. The [manual kernel update and reboot](validation.md#permanent-linux-guests) were a separate test. I have yet to observe an automatic reboot from the weekly calendar trigger.
