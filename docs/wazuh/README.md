# Security Monitoring

[Homelab](../../README.md) · [Sysmon deployment](sysmon/README.md) · [Local rules](rules/README.md)

## Objective

I deployed Wazuh to establish a Windows and Linux security monitoring baseline before running controlled attack simulations.

## Implementation

- Wazuh manager, indexer and dashboard on a dedicated Ubuntu VM.
- Five monitored endpoints: DC01, both Windows clients, the administration workstation and Web01.
- Internal TLS for the dashboard.
- Sysmon deployment via Active Directory Group Policy and centrally managed Wazuh agent configuration.

![Wazuh agent overview](../../screenshots/wazuh/wazuh-agents.png)

## Alert tuning

Initial alert volume was too high for practical investigation. I ranked noisy rules, inspected the underlying events and scoped exceptions to known patterns. A timestamp discrepancy also led me to correct NTP synchronization on two Linux guests.

[Alert tuning investigation](2026-12-19-tuning.md)

## Result

Five agents connected and 73 Sysmon alerts were indexed across three Windows hosts in a 30-minute sample on 12 December 2026. Local rule configuration passed validation and the manager restarted successfully. The effect of tuning on alert volume and retained live detection coverage has not yet been established.
