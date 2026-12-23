# Proxmox Security Patching — 2026-12-23

## Overview

| Attribute | Details |
|---|---|
| Maintenance date | 2026-12-23 |
| Scope | Proxmox VE hypervisor |
| Trigger | Newly disclosed security vulnerabilities |
| Maintenance type | Security patching and platform upgrade |
| Status | Host validation completed; functional validation pending |

## Vulnerability Assessment

Following the publication of CVE-2026-157312, installed package versions were reviewed against the reported Proxmox security advisories.

### PSA-2026-00144-1 — SPICE and VNC Console Vulnerabilities

Multiple vulnerabilities in Proxmox console components could allow authenticated users with relevant console permissions to compromise the hypervisor.

Associated CVEs: CVE-2026-157310, CVE-2026-157311, CVE-2026-157312, CVE-2026-157313 and CVE-2026-157866.

Both installed console packages were below the reported fixed version requirements.

### PSA-2026-00141-1 — PAM Authentication Error Handling

A vulnerability in PAM authentication error handling could permit unauthorized authentication. The installed libpve-access-control version was below the reported fixed version requirement.

Network segmentation reduces potential exposure but does not replace security patching.

## Package Changes

| Package | Previous version | Updated version |
|---|---|---|
| proxmox-ve | 9.2.0 | 9.3.0 |
| pve-manager | 9.2.26 | 9.3.1 |
| Active kernel | 7.0.14-28-pve | 7.0.14-36-pve |
| proxmox-kernel-helper | 9.2.1 | 9.2.3 |
| spiceterm | 3.4.2 | 3.4.3 |
| vncterm | 1.9.2 | 1.9.3 |
| libpve-access-control | 9.2.0 | 9.2.6 |

All three targeted packages reached the reported fixed versions.

## Remediation Procedure

The package lists were refreshed, the upgrade was simulated, and a full package upgrade was performed.

```bash
apt update
apt -s full-upgrade
apt full-upgrade
```

The virtual machines remained running during package installation. A newer kernel was installed while the previous kernel remained active, and /var/run/reboot-required was present. A controlled host reboot was performed using the existing VM startup configuration.

## VM Startup Configuration

| Order | VMID | Virtual machine | Startup delay |
|---:|---:|---|---:|
| 1 | 101 | opnsense-fw | 30 seconds |
| 2 | 102 | DC01 | 60 seconds |
| 3 | 100 | ubuntu-mgmt | 10 seconds |
| 4 | 106 | wazuh01 | 30 seconds |

The existing configuration was preserved. Configured startup delays provide sequencing but do not guarantee application readiness.

## Post-Reboot Validation

```text
7.0.14-36-pve
pve-manager/9.3.1/4cbab754a7da645d
ii  libpve-access-control  9.2.6
ii  spiceterm              3.4.3
ii  vncterm                1.9.3
```

| Validation | Observed result |
|---|---|
| SSH access | Successful |
| Hypervisor reboot | Successful |
| Updated kernel active | Confirmed |
| Targeted security packages installed | Confirmed |
| Failed systemd units | 0 |
| Remaining package upgrades | None reported by APT |
| Automatic VM startup | 4/4 successful |

Validation commands:

```bash
uname -r
pveversion
dpkg -l spiceterm vncterm libpve-access-control
systemctl --failed
apt list --upgradable
qm list
```

## Virtual Machine Status

| VMID | Virtual machine | Before maintenance | Last recorded status |
|---:|---|---|---|
| 100 | ubuntu-mgmt | Running | Running |
| 101 | opnsense-fw | Running | Running |
| 102 | DC01 | Running | Running |
| 103 | WIN11-01 | Running | Stopped |
| 104 | WIN11-02 | Running | Stopped |
| 105 | ubuntu-web01 | Running | Stopped |
| 106 | wazuh01 | Running | Running |
| 107 | kali01 | Stopped | Stopped |

All four automatically configured virtual machines resumed running. The remaining three previously running virtual machines require manual startup. Their recovery has not yet been confirmed.

## Outstanding Validation Items

| Item | Required evidence |
|---|---|
| Workload restoration | Confirm both Windows clients and the Ubuntu web server are running |
| Management interface | Successful Proxmox web interface access |
| Console functionality | Successful creation of a new console session |
| OPNsense | Routing, DNS resolution and outbound connectivity |
| Active Directory | Successful domain authentication and DNS resolution |
| Wazuh | Dashboard availability, five connected agents and fresh telemetry |
| Network segmentation | Confirm existing firewall restrictions remain effective |
| Backup readiness | Confirm backup recency and document restore-test status |
| Additional advisories | Review remaining Proxmox security advisories published on 21–23 December 2026 |

### Additional Security Advisory

PSA-2026-00148-1 (CVE-2026-137688) was identified during the documentation review. The reported fixed pve-qemu-kvm version is 11.1.3-5 or later. The pre-maintenance version was 11.1.3-1; the post-maintenance version has not yet been recorded.

```bash
dpkg -l pve-qemu-kvm
apt-cache policy pve-qemu-kvm
```

## Conclusion

The hypervisor upgrade, kernel activation and installation of the three targeted security packages were successfully verified from host output. No failed systemd units were reported, and automatic VM startup performed as expected.

The targeted packages meet the reported patch thresholds. Full operational recovery and broader vulnerability coverage remain subject to the outstanding validation checks.

## References

- [Proxmox — PSA-2026-00144-1](https://forum.proxmox.com/posts/878896/)
- [Proxmox — PSA-2026-00141-1](https://forum.proxmox.com/posts/878885/)
- [NIST NVD — CVE-2026-157312](https://nvd.nist.gov/vuln/detail/CVE-2026-157312)
- [Proxmox — Official Security Advisories](https://forum.proxmox.com/threads/proxmox-virtual-environment-security-advisories.149331/page-7)
