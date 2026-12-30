# Vulnerability Operations

[Homelab](../../README.md) · [Test results](validation.md) · [Source files](../../scripts/vulnops/README.md) · [Network design](../infrastructure/network-design.md)

When I checked an [Anacron advisory](cases/2026-12-26-cve-2026-159651.md), I had to inspect five systems to find the one that needed a fix. As my lab grew to ten VMs running Windows, Linux and OPNsense, repeating that work for every advisory became impractical.

I deployed the open-source [PatchMon](https://github.com/PatchMon/PatchMon) platform to see missing updates in one place. On my first [web server pilot](cases/2026-12-27-web01-patch-pilot.md), PatchMon and APT agreed on 135 outstanding packages. After the run, APT found zero. I still had to approve the run, reboot the VM and check that Nginx and both agents came back.

That last part shaped the automation. An idle workstation can start, patch and shut down again. My only domain controller needs an AD and DNS check before I can take the host offline. I split the work by dependency and gave each system an explicit recovery check.

## Architecture

![PatchMon collects inventory from seven endpoints. Proxmox maintains its host and orchestrates four on-demand VMs. The firewall, DC01 and three permanent Linux guests have independent schedules. DFIR01 stays manual.](diagrams/architecture.svg)

The inventory and maintenance scopes overlap. Three enrolled guests normally sit powered off. I treat their reports as observations from the last check-in. Kali can receive maintenance through the hypervisor while keeping its research VLAN isolated from PatchMon.

| Responsibility | Implementation | What I verify |
|---|---|---|
| [Package inventory](patchmon.md) | PatchMon agents, Docker Compose and internal PKI | Report contents against native package tools |
| [Physical host](proxmox.md) | Bash, systemd and native Proxmox startup | Package plan, DC01 guard, kernel and guest availability |
| [Firewall](opnsense.md) | Native firmware cron job | Configuration recorded, scheduled recovery still unobserved |
| [Permanent Linux guests](linux.md) | Daily security updates and staggered weekly maintenance | Package state, services, holds and restart requirements |
| [Windows](windows.md) | PowerShell and Windows Update Agent | Update results, restart state, AD and DNS |
| [On-demand guests](orchestration.md) | Python and QEMU Guest Agent | VM identity, guest exit status, boot change and final power state |

## Maintenance windows

![Weekly maintenance schedule in Europe/Amsterdam. Daily DC01 audit and Linux security updates. Tuesday management and DC01, Wednesday Proxmox, Thursday Wazuh, Friday PatchMon, Saturday on-demand guests, Sunday firewall at 03:00 in Amsterdam.](diagrams/weekly-schedule.svg)

I schedule the domain controller six hours before the hypervisor. The gap helps separate the changes. The [DC01 guard](proxmox.md#dc01-maintenance-guard) decides whether host maintenance can actually proceed.

Linux security updates keep their distribution timers. The daily DC01 task handles auditing and Defender intelligence. Only the weekly Windows task is intended to install approved OS updates on DC01. The times in the diagram are configured start times. I show all starts in Europe/Amsterdam. I verified the local clock on ubuntu-mgmt and the firewall time zone separately.

## What I tested

I started the workflows myself on 30 December 2026. Proxmox rebooted into its new kernel and recovered five guests. A two-guest Linux run finished in about 96 seconds. The first Windows client installed four updates but lost its guest agent during verification. I corrected the timing and tested the revised path on both clients.

The [validation record](validation.md) identifies which steps ran automatically after launch, which I performed by hand, and which recurring triggers had yet to fire.

## Earlier cases

- [23 December · Proxmox security patching](cases/2026-12-23-proxmox-security-patching.md)
- [26 December · Anacron applicability and remediation](cases/2026-12-26-cve-2026-159651.md)
- [27 December · Web server pilot with independent APT checks](cases/2026-12-27-web01-patch-pilot.md)
