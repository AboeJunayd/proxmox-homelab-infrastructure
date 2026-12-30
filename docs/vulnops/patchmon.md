# PatchMon

[Overview](README.md)

I deployed PatchMon on a dedicated Ubuntu VM in the security VLAN using Docker Compose: PatchMon, PostgreSQL, Redis and an Nginx reverse proxy.

- Internal CA and HTTPS/WSS on TCP 443.
- MFA enabled; database and Redis ports remain unpublished.
- Seven Windows and Linux agents enrolled across five VLANs.
- Centralized visibility into missing packages and reboot requirements.

![PatchMon dashboard](../../screenshots/vulnerability-management/09-seven-hosts.png)

PatchMon provides inventory and operator-initiated patching. Recurring maintenance is handled by native schedulers and custom automation.

[Web server patching example](cases/2026-12-27-web01-patch-pilot.md)
