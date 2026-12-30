# Sysmon deployment

[Security Monitoring](../README.md) · [Startup script](Install-Sysmon.ps1) · [Wazuh agent configuration](agent.conf)

## Implementation

I piloted Sysmon on DC01, then deployed it to both Windows workstations through a computer startup GPO running as SYSTEM. The script activates built-in Sysmon using a reviewed configuration; changes to an existing installation require a separate procedure.

![Sysmon Group Policy links](../../../screenshots/wazuh/sysmon/links.webp)

I created a Windows agent group in Wazuh and centrally configured collection of Sysmon's Operational event channel.

![Wazuh Windows agent synchronization](../../../screenshots/wazuh/sysmon/sync.webp)

## Result · 12 December 2026

| Host | Process creation | File creation |
|---|---:|---:|
| DC01 | 0 | 1 |
| WIN11-01 | 25 | 11 |
| WIN11-02 | 25 | 11 |
| **Total** | **50** | **23** |

Wazuh indexed 73 alerts across three Windows hosts during a 30-minute sample. The exact Sysmon XML is not published; the source files are not a complete standalone deployment. This result confirms alert ingestion for the observed event types, not complete Sysmon coverage or raw event retention.
