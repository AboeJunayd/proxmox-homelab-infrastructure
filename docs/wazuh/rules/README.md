# Local Wazuh rules

[Wazuh overview](../README.md) · [Sysmon onboarding](../sysmon/README.md)

## Configuration provenance

- [local_rules.xml](local_rules.xml) combines the earlier snapshot with the [19 December changes](../2026-12-19-tuning.md). The final manager listing confirmed IDs and levels for 100110–100125. Conditions and group placement were reconstructed from excerpts and scripts. Verify 100106 and its interaction with 100116 against the live manager.
- [uutils_md5sum_rules.xml](uutils_md5sum_rules.xml) uses the saved 100510 rule and the documented additions 100511–100516. Live host matching still needs validation.
- Rule 100109 uses a placeholder instead of the real domain account SID. It will not match a real account as published. Keep the exact SID match when comparing with the live rule.

These are reconstructed homelab snapshots for review, not fresh exports or deployment-ready files. Do not copy them over the manager configuration. Compare them with current exports first.

## Windows and authentication

| Local ID | Level | Scope and evidence |
|---|---:|---|
| 100100 | 0 | Parent 60137, broad logoff suppression. Initial sign-out supported the expected result. |
| 100101 | 0 | Parent 60106, type 3 network logons for listed domain accounts. Guest and krbtgt are included. Compromised accounts can match. |
| 100102 | 0 | Per-user service registry keys and values. Historical path matches covered 236/242 value deletions and 61/62 key deletions. Live reduction pending. |
| 100103–100105 | 0 | Successful Security-SPP scheduling and BITS startup changes in both directions. See XML for conditions. |
| 100106 | 0 | Proposed scope narrowed to PAM 5501 after the original user match failed for sudo. Verify the deployed revision and other PAM sessions. |
| 100107 | 1, no_log | Count parent 5503 failures for login and xfce4-screensaver. |
| 100108 | 10 | Six failures in 300 seconds per account and agent. Screen unlock threshold and account separation passed logtest. Console and cross-host isolation pending. |
| 100109 | 0 | Parent 67028, Windows 4672 for KCPROJECTS account adminkc with SID ending in 1111. Covers all hosts and privilege sets. Session origin is unchecked. |
| 100115 / 100116 | 3 | Restored visibility for adminkc sudo commands (5402) and root session openings (5501). The earlier level 0 tests predate this change. |

Keep 5502, 5557 and 2501 visible. Review broad administrator exceptions before testing detection coverage.

## 19 December rule register

Counts below come from separate rolling seven-day exports. They describe the original observations, not the number of matches after deployment.

| ID | Parent | Level | Scope | Observed |
|---|---|---:|---|---:|
| 100110 | 594 | 3 | Scheduled TPM WMI key mtime only | 416 |
| 100111 | 750 | 3 | Seven Windows Time runtime values | 242 |
| 100112 | 750 | 3 | DHCP lease and renewal timestamps | 104 |
| 100113 | 750 | 3 | VSS SPP diagnostic enter and leave values | 16 |
| 100114 | 750 | 3 | ReadyBoost runtime values | 2 |
| 100117 | 92213 | 3 | SYSTEM, Edge updater path and versioned installer in the designated profile | 196 by image |
| 100118 | 92058 | 3 | System integrity, SYSTEM, PcaSvc parent and exact sdbinst arguments | 487 |
| 100119 | 92021 | 0 | Wazuh agent starts SYSTEM PowerShell with one of seven policy queries and cleanup | 378 |
| 100120 | 92066 | 3 | SecEdit export to secpol.cfg with corresponding PowerShell command | 378 |
| 100121 | 92205 | 3 | SYSTEM PowerShell creates a matching SystemTemp policy test script | 480 |
| 100122 | 92066 | 3 | SecEdit export to secexport.cfg for LSAAnonymousNameLookup | 14 |
| 100123 | 594 | 3 | Scheduled mtime only on four Windows Time keys | 156 |
| 100124 | 594 | 3 | Scheduled mtime only on selected BAM user keys | 66 |
| 100125 | 550 | 5 | Scheduled CUPS subscriptions.conf and .O changes with specific attributes | 26 |

Only 100119 uses level 0 in this range. Its command line is specific, but matching activity can disappear from the alert index. Confirm the parent process independently and test a command outside the list. Rules 100120 and 100122 inspect the PowerShell parent, not the grandparent.

## Linux rootcheck

All entries use parent 510 at level 0. Both hosts means ubuntu-web01 and xubuntu-vm. The two paths are /bin and /usr/bin.

| ID | Host scope | Commands |
|---|---|---|
| 100510 | All agents, original generic signature | cat, chgrp, chmod, chown, date, echo, env, ls, md5sum, uname |
| 100511 | ubuntu-web01 | /bin/ls, overlaps 100515 |
| 100512 | Both hosts | cat, chgrp, chmod, chown, echo |
| 100513 | Both hosts | env |
| 100514 | Both hosts | uname |
| 100515 | Both hosts | ls |
| 100516 | xubuntu-vm | df |

Rules 100512–100516 use both paths and specific signature text. Package checks supported the rust-coreutils attribution. On ubuntu-web01, df resolved to GNU coreutils and had no hits. Verify hostname matching on fresh scans and retain alerts for other signatures.

## Manager reconciliation

Compare both files under `/var/ossec/etc/rules/` with the repository. If you later make a manager change, run `sudo /var/ossec/bin/wazuh-analysisd -t` and validate with fresh events after the planned reload. The rule 533 listening-port comparison was adjusted separately in command configuration. The Firefox UDP filter on xubuntu-vm still needs live verification.
