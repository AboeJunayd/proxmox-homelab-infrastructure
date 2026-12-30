# Local Wazuh rules

[Security Monitoring](../README.md) · [Tuning investigation](../2026-12-19-tuning.md)

## Source files

- [local_rules.xml](local_rules.xml) — 27 manager rule definitions captured on 19 December 2026. Rule 100109 contains a masked SID and will not match a real account as published.
- [uutils_md5sum_rules.xml](uutils_md5sum_rules.xml) — rootcheck exceptions 100510–100516; the separate file has not been reconciled against a fresh manager export.

## Rule scope

| Rules | Purpose |
|---|---|
| 100100–100109 | Logon/logoff, recurring service and registry events, privilege and authentication-failure handling |
| 100110–100114, 100123–100125 | Runtime registry and CUPS changes |
| 100115–100116 | Restore visibility for selected sudo activity |
| 100117–100122 | Edge updater, compatibility service and Wazuh policy-check activity |
| 100510–100516 | Known uutils rootcheck signatures; package ownership and integrity checked |

Rule 100108 alerts on six failures within 300 seconds per account and agent; the screen-unlock threshold and account separation passed logtest. Rule 100106 may overlap with 100116.

Level-zero rules can hide malicious activity matching the same conditions, including compromised-account logons or privilege use. These are lab-specific review copies, not a production-ready suppression policy. Live matching and retained detection coverage are not established.
