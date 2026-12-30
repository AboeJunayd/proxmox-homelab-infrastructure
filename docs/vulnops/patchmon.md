# PatchMon

[Overview](README.md)

I deployed PatchMon on a dedicated Ubuntu VM in the security VLAN using Docker Compose: PatchMon, PostgreSQL, Redis and an Nginx reverse proxy.

- Internal CA trust, HTTPS/WSS on TCP 443 and MFA.
- Database and Redis ports remain unpublished.
- Seven Windows and Linux agents across five VLANs report missing packages and reboot requirements.

PatchMon provides inventory and operator-initiated patching. Recurring maintenance runs through native schedulers and custom automation.

[Web server patching example](cases/2026-12-27-web01-patch-pilot.md)
