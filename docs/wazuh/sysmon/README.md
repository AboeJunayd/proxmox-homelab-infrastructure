# Sysmon onboarding with Group Policy and Wazuh

[Wazuh overview](../README.md) · [Local rules](../rules/README.md)

On 12 December 2026, Wazuh 4.14.10 indexed **73 Sysmon alerts from three Windows hosts** in a 30-minute window. DC01 served as the pilot. The workstations received a computer startup policy. All three agents retained their default membership.

| Host | Agent | Installation | Process Create (1) | File Create (11) | Last alert, CET |
|---|---|---|---:|---:|---|
| DC01 | 002 | Manual, Server 2025 | 0 | 1 | 21:53:04 |
| WIN11-01 | 004 | Windows 11, developer OU | 25 | 11 | 22:19:40 |
| WIN11-02 | 005 | Windows 11, workstation OU | 25 | 11 | 22:19:17 |

The earlier DC01 pilot also produced event 1 at 21:27:03 CET. Sysmon recorded wazuh-agent.exe launching net.exe with command line `net user`. Wazuh indexed rule 92031 (T1087) about four seconds after process creation. The parent suggests agent activity. The exact task remains unconfirmed.

## 1. Pilot central collection

The local Windows agent configuration listed Application, Security, System and the active response log. The default group had an empty configuration. I created a windows group and assigned DC01 first.

![DC01 retains default membership and joins windows](../../../screenshots/wazuh/sysmon/pilot.webp)

On wazuh01, stage [agent.conf](agent.conf) as `/var/ossec/etc/shared/windows/.agent.conf.tmp` with the original file permissions. Merge the localfile block if the group already has settings. Validate before publishing.

```bash
sudo /var/ossec/bin/verify-agent-conf -f /var/ossec/etc/shared/windows/.agent.conf.tmp
```

After a successful check, activate the file.

```bash
sudo mv /var/ossec/etc/shared/windows/.agent.conf.tmp /var/ossec/etc/shared/windows/agent.conf
```

## 2. Deploy built-in Sysmon

The [startup script](Install-Sysmon.ps1) and agent configuration reproduce the rollout instructions. The exact Sysmon XML remains on DC01. Place the reviewed `sysmon-config.xml` beside the script before linking the policy. The lab profile used schema 4.90, SHA256, process creation, selected network connections and file extensions, plus events 6, 8, 19–21 and 25.

```text
\\ad.kcprojects.test\SYSVOL\ad.kcprojects.test\scripts\Sysmon\Install-Sysmon.ps1
```

The computer startup script runs as SYSTEM. On the folder and both files, Authenticated Users and Server Operators had read and execute access. Administrators and SYSTEM had full control.

In **SEC - Sysmon Deployment**, open Computer Configuration → Policies → Windows Settings → Scripts (Startup/Shutdown) → Startup → **PowerShell Scripts**. Enter the UNC path and leave parameters empty.

![Adding the PowerShell startup script](../../../screenshots/wazuh/sysmon/startup.webp)

Link the policy to Lab-Developer-Workstations and Workstations.

![Both workstation OU links in Group Policy Management](../../../screenshots/wazuh/sysmon/links.webp)

## 3. Check policy and installation separately

Run `gpupdate /force` and `gpresult /r /scope computer` in elevated PowerShell. WIN11-01 applied both the Sysmon policy and the Defender hardening policy.

![Applied computer policies on WIN11-01](../../../screenshots/wazuh/sysmon/policy.webp)

Restart the workstation, then inspect the service and deployment log.

```powershell
Get-Service *Sysmon*
Get-Content C:\Windows\Temp\Sysmon-Deployment.log
```

The captured installation took five seconds. If feature activation requires a reboot, the script retries at the next startup. Any existing Sysmon service causes an early exit, even if stopped. Later XML changes require a separate update procedure.

![Running service and successful installation at 22:07:42 CET](../../../screenshots/wazuh/sysmon/installation.webp)

## 4. Enroll and verify both workstations

On wazuh01, add the two agent IDs to the existing group.

```bash
sudo /var/ossec/bin/agent_groups -a -i 004 -g windows
sudo /var/ossec/bin/agent_groups -a -i 005 -g windows
sudo /var/ossec/bin/agent_groups -l
```

![Five default members and three Windows members](../../../screenshots/wazuh/sysmon/groups.webp)

Check each ID with `sudo /var/ossec/bin/agent_groups -S -i 002`, repeating for 004 and 005.

![All three agents report synchronized](../../../screenshots/wazuh/sysmon/sync.webp)

## 5. Confirm indexed alerts

Run this in Dashboard Dev Tools. The rolling window changes on every run. The recorded result above had 33 successful shards and zero failures.

```json
GET /wazuh-alerts-4.x-*/_search
{
  "size": 0,
  "query": {"bool": {"filter": [
    {"range": {"timestamp": {"gte": "now-30m"}}},
    {"term": {"data.win.system.providerName": "Microsoft-Windows-Sysmon"}}
  ]}},
  "aggs": {"agents": {
    "terms": {"field": "agent.name", "size": 10},
    "aggs": {
      "event_ids": {"terms": {"field": "data.win.system.eventID", "size": 30}},
      "last_seen": {"max": {"field": "timestamp"}}
    }
  }}
}
```

Both logall and logall_json were disabled. This query measures alerts only. The whoami.exe test produced no matching alert, leaving receipt of that specific event unresolved. Coverage of the other configured event types and raw event retention remain open.
