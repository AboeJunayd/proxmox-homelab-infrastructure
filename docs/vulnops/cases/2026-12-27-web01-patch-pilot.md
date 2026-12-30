# Web server patch pilot · 27 December 2026

[Vulnerability Operations](../README.md) · [PatchMon deployment](../patchmon.md)

I selected ubuntu-web01 (Ubuntu 26.04.1 LTS, VLAN 50) for the pilot because I could check a live Nginx site and two agents without starting with the domain controller or monitoring server. I wanted to establish whether PatchMon 2.1.8 agreed with APT and whether the workload recovered.

## Before the change

I refreshed the local package lists and compared the upgrade count with the dashboard.

```bash
sudo apt update
apt list --upgradable
```

![Web01 dashboard and local APT list both showing 135 outstanding packages](../../../screenshots/vulnerability-management/01-web01-pre-patch-validation.png)

PatchMon reported 722 installed packages, four repositories, 135 outdated packages and 105 security updates. APT also listed 135 upgrades. I independently checked the total, leaving the security classification as PatchMon's assessment.

## Operator-approved run

I selected **Patch all** on one host, overrode the timing and approved immediate execution myself. This path offered a second approver, which I did not use. It did not perform a dry run. I have no record confirming a pre-change snapshot for this pilot.

<details>
<summary>Timing, approval, scope and live APT output</summary>

![Immediate timing override](../../../screenshots/vulnerability-management/02-patch-timing.png)

![Operator approves the run](../../../screenshots/vulnerability-management/03-patch-approval.png)

![Submission restricted to one host](../../../screenshots/vulnerability-management/04-patch-submit.png)

![APT downloads shown by PatchMon](../../../screenshots/vulnerability-management/05-patch-live-output.png)

</details>

The run started at 17:56:35 CET and finished at 17:57:36 CET. PatchMon received a new report.

![PatchMon completed the run in 61 seconds and reported 140 affected packages](../../../screenshots/vulnerability-management/06-patch-completed.png)

**135 outstanding and 140 affected measure different things.** I did not reconcile the five-package difference against APT transaction history. The 61 seconds cover the patch operation only.

## Independent check and restart

I ran `sudo apt update` again. All four repositories answered and APT reported `All packages are up to date.`

![Completed run and local APT result showing zero pending packages](../../../screenshots/vulnerability-management/07-web01-post-patch-validation.png)

The update deferred several service restarts and Ubuntu requested a reboot. I checked the services, restarted the VM, reconnected over SSH and repeated the checks.

```bash
systemctl is-active nginx wazuh-agent patchmon-agent
uname -r
test -f /var/run/reboot-required && echo "Reboot required" || echo "No reboot required"
```

![Nginx and both agents active after reboot, kernel 7.0.0-56-generic and no remaining reboot marker](../../../screenshots/vulnerability-management/08-web01-post-reboot.png)

Nginx, the Wazuh agent and the PatchMon agent were active on kernel `7.0.0-56-generic`. No further reboot was required. The HTTPS site and agent connections worked. I did not test full application behavior or Wazuh ingestion in this run.

The remaining manual work was managing power state and verifying recovery. I later used this same VM to test the [on-demand orchestrator](../orchestration.md).
