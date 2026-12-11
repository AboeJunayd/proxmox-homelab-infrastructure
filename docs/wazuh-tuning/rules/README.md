# Local Wazuh Rules

Source directory on the manager: `/var/ossec/etc/rules/`.

| File | Local rule IDs | Purpose |
|---|---|---|
| `local_rules.xml` | `100100`–`100105` | Logoff, selected network logons, per-user service registry additions, Software Protection scheduling and BITS startup changes |
| `uutils_md5sum_rules.xml` | `100510` | Investigated generic uutils rootcheck matches |

XML exports are pending collection from the manager. The filenames above describe deployed configuration, not files already included in this directory.

Before publishing exports, check account and domain names and confirm IDs are unique. Preserve regex semantics when anonymizing values.

Validate changes on the manager with `sudo /var/ossec/bin/wazuh-analysisd -t`; a successful configuration check does not prove event matching or detection coverage.
