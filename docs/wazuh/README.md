# Wazuh Tuning & Baseline

After establishing the infrastructure, Wazuh generated over 10,000 alerts before controlled attack simulations began. I ranked rules by frequency, inspected the underlying events and measured recurring patterns before adding local suppression rules.

The objective is a usable baseline for attack simulations, detection development, use case testing and subsequent hardening.

[Sysmon onboarding](sysmon/README.md) · [Rule register and validation](rules/README.md)

## 19 December 2026 · Tuning review

I reviewed 5,253 alerts over seven days. The three most recent Edge file events also exposed a timing issue. The manager timestamp preceded the endpoint timestamp by about 12.4 seconds. I traced the clock drift, configured two Linux guests to use OPNsense and verified synchronization.

[Investigation, measurements and follow-up tests](2026-12-19-tuning.md)

After the final restart, the manager was active and all five agents were connected. I confirmed the levels of all 16 rules from 100110 through 100125 on disk. Live matching and the effect on alert volume remain open.

## Initial Tuning

| Source rule | Suppression scope |
|---|---|
| `60137` | Windows logoff events matching this rule |
| `60106` | Successful network logons (type 3) for explicitly listed existing domain accounts |
| `752`, `598` | Registry value and key additions for listed Windows per-user service instances |
| `60642` | Successful Software Protection scheduling: Security-SPP event `16384` |
| `61104` | BITS startup changes between automatic and manual, in both directions |
| `510` → `100510` | Exact investigated generic rootcheck signature for ten uutils command names under `/bin` and `/usr/bin` |

For uutils, package ownership and `dpkg --verify` checks found no discrepancies. Registry changes involving Defender exclusions, SAM and firewall settings were retained.

Systemd failures were investigated separately. A firmware notifier repeatedly failed under LightDM because Snap rejected its home directory. A `ConditionUser=!lightdm` override was added; verification after a new LightDM session remains pending.

## Validation Boundaries

Configuration checks passed and the manager restarted successfully. An initial logoff test supported the expected suppression; the remaining exceptions still require validation against live events and controlled detection tests.

These are lab-specific tradeoffs: malicious network logons using listed accounts and malicious activity matching other suppression conditions can also be hidden. Suppressed events are not automatically retained as searchable raw logs.

## Next Steps

- Verify suppression and retained detection coverage.
- Preserve history and compare equivalent coverage windows. Record deployment times and outages.
- Build dashboards and develop detection use cases through controlled attack simulations.

Tuning is ongoing. This directory will be updated as testing identifies new noise patterns, detection gaps and hardening opportunities.

On 12 December 2026, all three Windows agents synchronized and produced indexed Sysmon alerts.
