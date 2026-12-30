# PatchMon deployment and enrollment

[Vulnerability Operations](README.md) · [Web server pilot](cases/2026-12-27-web01-patch-pilot.md) · [Firewall policy](../infrastructure/firewall-configuration.md)

I installed PatchMon 2.1.8 on 27 December 2026 in the security VLAN. My first requirement was a credible package inventory. An agent could connect over WebSockets while Nginx rejected its entire report, so I checked both delivery and the package counts.

## Docker deployment

I provisioned patchmon01 (VM 109) with 2 vCPUs, 2 GiB RAM and a 25 GiB ext4 disk on Proxmox VE 9.3.1. I used a minimized Ubuntu Server 24.04.5 LTS installation, a static address on VLAN 40, OpenSSH and QEMU Guest Agent. I installed Docker Engine and Compose from Docker's HTTPS repository, ran `hello-world` and kept Docker administration behind `sudo`.

```mermaid
flowchart TD
    R["Management, DMZ, workstations and DC01"] --> F["OPNsense exceptions"]
    F --> N["Nginx · HTTPS and WSS · 443"]
    L["Local security VLAN agents"] --> N
    N --> P["PatchMon server · 3000"]
    P --> D["PostgreSQL · 5432"]
    P --> Q["Redis · 6379"]
```

| Compose service | Image | Network access |
|---|---|---|
| nginx | `nginx:stable-alpine` | Frontend only, publishes TCP 443 |
| server | `ghcr.io/patchmon/patchmon-server:2.1.8` | Frontend and internal network |
| database | `postgres:17-alpine` | Internal only, persistent volume |
| redis | `redis:7-alpine` | Internal only, persistent volume |

I used `patchmon-frontend` and an isolated `patchmon-internal` bridge with `internal: true`. The application, database and queue ports stay unpublished. Guacamole remains disabled by its Compose profile. No container has privileged mode or a Docker socket mount.

I kept the Compose project under `/opt/patchmon`. The environment file has mode `600`. Nginx mounts its configuration and TLS files read-only and uses `no-new-privileges`. I set log rotation to three 10 MB files per container and `unless-stopped` for restart behavior. I verified [container recovery](linux.md#package-boundaries) separately from image updates.

| Deployment stage | VM memory | Disk use |
|---|---:|---:|
| Minimal Ubuntu | 299 MiB | 4.3 GiB |
| With Docker | 363 MiB | 4.7 GiB |
| With the first three containers | 469 MiB | Unmeasured |

The three initial containers used about 116 MiB combined. I took these readings before adding Nginx and enrolling agents. I have no equivalent full-load measurement.

## Private PKI and TLS

I created a two-year RSA-4096 root CA in OPNsense with SHA-256. I generated each server key on its own host and submitted only the CSR to the CA. I returned the signed certificate to the service and distributed the public root separately. Each 365-day leaf requested DNS and IP subject alternative names.

| Service | Key | Scope and validation |
|---|---|---|
| PatchMon | RSA-3072 | Verified the certificate chain and matching key. A CA-verified HTTPS request returned HTTP 200. |
| Web01 Nginx | RSA-4096 | Requested both site and host names. Checked the matching key, `nginx -t`, TCP 443, HTTP 200 and browser trust. |
| Wazuh dashboard | RSA-4096 | Replaced the browser-facing certificate, restarted the dashboard and checked browser trust. The internal manager and indexer trust stayed unchanged. |

I checked the issued certificate's subject, issuer, dates and SANs, verified its server purpose and compared public key material. The IP-based tests do not establish DNS resolution for every requested SAN. The [network record](../infrastructure/network-design.md) covers the tested site name.

### Service settings

- **PatchMon.** Nginx terminates TLS 1.2/1.3 and proxies to `http://server:3000`. I configured WebSocket upgrades, 86,400-second WebSocket timeouts, disabled proxy buffering and server tokens, and matched the CORS origin to the HTTPS endpoint.
- **Web01.** I backed up the site configuration, retained the existing document root, and redirected the site's TCP 80 virtual host to HTTPS. The default HTTP virtual host remained separate. I validated the site after reloading Nginx.
- **Wazuh.** I backed up `opensearch_dashboards.yml` and changed only `server.ssl.key` and `server.ssl.certificate`. The dashboard service owns the private key with mode `600`. I retained the original certificate files.

These were the local checks I used for the proxy and certificate.

```bash
cd /opt/patchmon
sudo docker compose ps
sudo docker compose exec nginx nginx -t
```

```bash
openssl verify -purpose sslserver -CAfile KCProjects-Root-CA_crt.pem ubuntu_web01_nginx_crt.pem
openssl x509 -in ubuntu_web01_nginx_crt.pem -noout -subject -issuer -dates -ext subjectAltName
```

## Agent enrollment

I enabled MFA, kept SSL bypass disabled and generated a separate enrollment command for each host. Those commands contain credentials. I ran them on the operating systems, including the PatchMon VM itself, outside the containers.

- On Ubuntu I installed the verified public CA under `/usr/local/share/ca-certificates/`, updated the trust store, tested HTTPS and checked `patchmon-agent` and its log.
- On Windows I imported the CA into the local machine's Trusted Root Certification Authorities store and ran enrollment from elevated PowerShell. I checked the connection and the report separately.
- Agent-initiated WSS carries reporting and commands over TCP 443. I allowed the management workstation, web server, workstation subnet and DC01 through the relevant source interfaces before private-network blocks. Traffic within VLAN 40 stays local. Only the management path needs SSH to patchmon01.

| VLAN | Reporting hosts on 27 December | Count |
|---|---|---:|
| Management · 10 | ubuntu-mgmt, reported as `xubuntu-vm` | 1 |
| Servers · 20 | DC01 | 1 |
| Workstations · 30 | WIN11-01 and WIN11-02 | 2 |
| Security · 40 | wazuh01 and patchmon01 | 2 |
| DMZ · 50 | ubuntu-web01 | 1 |

![PatchMon showing seven reporting hosts, zero hosts needing updates and a reboot flag for wazuh01](../../screenshots/vulnerability-management/09-seven-hosts.png)

All seven agents reported version 2.1.8. The dashboard showed zero hosts needing updates and one reboot flag for **wazuh01**. This was a point-in-time observation. I independently checked Web01 with APT on the same day. The later [Windows scans](windows.md) used different dates and cannot establish agreement with this dashboard snapshot.

## Troubleshooting

### WebSocket connected, empty inventory

The management workstation appeared up to date although it had no package inventory. `Report Now` finished almost instantly. The agent log showed 1,851 packages and four repositories detected locally, followed by the actual failure.

```text
report_now failed: update request failed with status 413
413 Request Entity Too Large (nginx)
```

I backed up the proxy configuration and set `client_max_body_size 10m;` in the HTTPS server block. After `nginx -t` and a reload, the next upload populated the inventory. Four repositories appeared subsequently. I now check report age, package count and repository coverage alongside connection state.

### APT lock and mirror failures

I observed an APT lists lock. By the time I checked the PID the process had exited. I waited for normal release and left the lock file intact. The next refresh exposed a separate network problem. Ubuntu was using HTTP mirrors behind an HTTPS-only egress rule.

I allowed the discrete ports 80 and 443 in `WEB_PORTS` after the private-network block. APT then refreshed successfully. This was an egress change. I treated PatchMon's `Disable apt download retries` setting for [CVE-2026-109518](https://ubuntu.com/security/CVE-2026-109518) separately from the installed APT version and native unattended upgrades.

### Windows certificate checks

Early enrollment first timed out, then reached TLS and returned `CRYPT_E_NO_REVOCATION_CHECK` (`0x80092012`). A one-off curl request with [best-effort revocation handling](https://curl.se/docs/manpage.html#--ssl-revoke-best-effort) returned HTTP 200. I kept the global Windows settings intact. Enrollment succeeded, but the availability of the internal CA's revocation information remained unverified. I investigated [Windows Update egress](windows.md#when-zero-updates-was-a-failed-scan) separately.

## Operational limits

The Linux agent ran as root. The dashboard and agent API share a listener, and the platform supports remote terminal access. I treat this as privileged infrastructure. Network reachability alone cannot demonstrate UI isolation or the scope of remote commands. I did not validate container isolation, CA recovery, automated renewal, image digest pinning or alert delivery during the pilot.

I used PatchMon to initiate a reviewed [patch run](cases/2026-12-27-web01-patch-pilot.md). Its timing policy applied to a submitted job. I assigned recurring initiation to the [platform schedules](README.md#maintenance-windows).

## References

[PatchMon releases](https://github.com/PatchMon/PatchMon/releases) · [Admin guide](https://patchmon.net/docs/patchmon-admin-guide) · [Nginx body limit](https://nginx.org/en/docs/http/ngx_http_core_module.html#client_max_body_size) · [OPNsense trust](https://docs.opnsense.org/manual/certificates.html) · [Firewall rules](https://docs.opnsense.org/manual/firewall.html) · [Windows certutil](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/certutil) · [Wazuh dashboard certificates](https://documentation.wazuh.com/current/user-manual/wazuh-dashboard/configuring-third-party-certs/index.html)
