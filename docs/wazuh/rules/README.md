# Local Wazuh rules

[Wazuh overview](../README.md) · [Sysmon onboarding](../sysmon/README.md)

## Configuration provenance

- [local_rules.xml](local_rules.xml) starts from the saved manager output. The first PAM/sudo group reflects the later documented change for 100106, 100115, and 100116. The final state of 100106 still needs to be checked against the manager.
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
| 100115 / 100116 | 0 | sudo for adminkc via program name and message, parents 5402 and 5501 respectively. Logtest sequence 5403 → 100115 → 100116. Operator confirmed a negative test and restart. |

Keep 5502, 5557 and 2501 visible. Review broad administrator exceptions before testing detection coverage.

## File integrity monitoring under review

Keep these rules at **level 5**. The counts are historical candidates. The last check found zero matches and the relevant events predated the changes. Test an in-scope change and a nearby out-of-scope change for each rule.

| ID | Parent | Scope | Candidates |
|---|---|---|---:|
| 100110 | 594 | TPM/WMI scheduled, mtime only | 66 |
| 100111 | 750 | Seven W32Time values | 37 |
| 100112 | 750 | DHCP LeaseObtainedTime, LeaseTerminatesTime, T1, T2 | 16 |
| 100113 | 750 | VSS Diag SPP Enter/Leave for SppEnumGroups and SppGetSnapshots | 8 |
| 100114 | 750 | Four ReadyBoost values | 8 |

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
