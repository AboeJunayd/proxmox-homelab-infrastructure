# Local Wazuh Rules

Exports supplied from `/var/ossec/etc/rules/` on the manager.

| File | Local rule IDs | Purpose |
|---|---|---|
| [local_rules.xml](local_rules.xml) | `100100`–`100105` | Logoff, selected network logons, per-user service registry additions, Software Protection scheduling and BITS startup changes |
| [uutils_md5sum_rules.xml](uutils_md5sum_rules.xml) | `100510` | Investigated generic uutils rootcheck matches |

The exports retain the deployed lab account/domain names and the stock SSH example (`100001`). Rule `100102` matches both key and value additions; its exported description still mentions only values.

These are environment-specific snapshots, not a general deployment baseline. The uutils exception applies to all agents matching its paths and signature.

Manager configuration checks passed on Wazuh 4.14.10; live matching and retained detection coverage are not yet fully verified. Validate with `sudo /var/ossec/bin/wazuh-analysisd -t` before restarting the manager.
