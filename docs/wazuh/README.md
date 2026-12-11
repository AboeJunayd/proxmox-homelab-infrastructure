# Wazuh Tuning & Baseline

After establishing the infrastructure, Wazuh generated over 10,000 alerts before controlled attack simulations began. I ranked rules by frequency, inspected the underlying events and measured recurring patterns before adding local suppression rules.

The objective is a usable baseline for attack simulations, detection development, use case testing and subsequent hardening.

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
- Clear historical alerts after validation and establish a new measurement point.
- Build dashboards and develop detection use cases through controlled attack simulations.

Tuning is ongoing. This directory will be updated as testing identifies new noise patterns, detection gaps and hardening opportunities.

Technical configuration: [rules](../../config/wazuh/rules).
