# Firewall Configuration

[Back to project overview](../../README.md)

OPNsense controls routed traffic between the six lab VLANs and provides restricted outbound connectivity.

## Policy Structure

The documented IPv4 policy follows this order on each source interface:

1. Permit required gateway and inter-VLAN services.
2. Block other traffic to private networks.
3. Permit selected internet access.
4. Deny unmatched traffic.

Required exceptions must precede the private-network block. Otherwise, that block can prevent legitimate traffic from reaching its allow rule.

Rules are stateful: return traffic matching an established state does not require a broad reverse allow rule.

## Required Traffic Flows

| Source | Destination | Service | Purpose |
|---|---|---|---|
| Management workstation | Management gateway | HTTPS, DNS and ICMP | Firewall administration, name resolution and connectivity checks |
| Management workstation | Wazuh | HTTPS and SSH | Dashboard access and host administration |
| Management workstation | Web01 | SSH and TCP 443 | Web server administration and HTTPS validation |
| Windows workstations | DC01 | DNS and required AD services | Domain discovery, authentication and Group Policy |
| Windows workstations | Web01 | HTTP | Internal web service testing |
| Five monitored endpoints | Wazuh | TCP 1514 | Agent communication |
| Servers, security and DMZ hosts | Their local gateway | DNS and ICMP | Name resolution and gateway checks |
| Lab zones | Internet destinations | TCP 443, after preceding restrictions | Restricted outbound connectivity |
| Selected Linux hosts | Internet destinations | TCP 80/443 (WEB_PORTS), after preceding restrictions | Package repository access |
| Management workstation | PatchMon | TCP 22 and 443 | SSH, dashboard and agent communication |
| DC01 | Internet destinations after private-network restrictions | TCP 80 and 443 | Windows Update and certificate status checks |
| Management workstation, wazuh01 and patchmon01 | Respective OPNsense gateway | UDP 123 | Time synchronization |
| Web01, Windows workstations and DC01 | PatchMon | TCP 443 | Agent communication |

This is a service-level summary. It does not reproduce every rule, alias or AD port definition. The December 27 [PatchMon deployment](../vulnops/patchmon.md) records additional exceptions and transport validation. `WEB_PORTS` contains only TCP ports 80 and 443. The rules using it follow the private-network block. I tested Windows Update egress on [DC01](../vulnops/windows.md). I did not separately verify the Windows-to-Web01 HTTPS path.

Agent enrollment is separate from ongoing Wazuh agent communication.

## VLAN 60 policy

The floating IPv4 rule `Block_Internal_to_RESEARCH` blocks new connections to the research subnet from LAN, MANAGEMENT, SERVERS, WORKSTATIONS, SECURITY and DMZ. The following table describes the intended inbound rules on RESEARCH in evaluation order. Dnsmasq manages DHCP exceptions separately.

| Order | Action | Destination | Protocol |
|---|---|---|---|
| 1 | Pass | RESEARCH address | IPv4 TCP/UDP 53 |
| 2 | Block | This Firewall | All IPv4 |
| 3 | Block | PRIVATE_NETWORKS | All IPv4 |
| 4 | Block | Any | All IPv6 |
| 5 | Pass | Outside PRIVATE_NETWORKS | IPv4 TCP 80 |
| 6 | Pass | Outside PRIVATE_NETWORKS | IPv4 TCP 443 |

The pass rules use RESEARCH network as source. The DNS exception comes before both IPv4 blocks so clients can query Unbound. The web rules exclude RFC 1918 destinations, but do not limit traffic to update servers or guarantee that every destination is public. Automatic WAN source NAT includes RESEARCH. Firewall policy determines which connections may leave.

## Private Network Restrictions

The `PRIVATE_NETWORKS` alias is used to restrict access to private destinations, including the upstream home network.

Explicit service exceptions allow necessary internal connections before this block is evaluated. The alias contents determine which destinations the block covers.

Proxmox host management remains on the upstream network. Guest access is restricted through OPNsense, while the host firewall separately limits management access.

No public inbound port forward is configured for Nginx or Wazuh.

## Management access during cutover

During management VLAN cutover, an intended HTTPS exception was placed after the private-network block.

Packet capture showed incoming TCP SYN packets without a successful handshake. Firewall logging identified the matching block rule.

Correcting the rule order restored GUI access. The [investigation](troubleshooting.md) records the console recovery and retest.

## SECURITY VLAN Rule Configuration

![OPNsense SECURITY VLAN interface rules](../../screenshots/firewall/security-vlan-rules.png)

*Historical manual IPv4 interface rules for VLAN 40, captured before the PatchMon rollout. The rules allowed gateway ICMP and DNS, blocked other private destinations and then permitted outbound HTTPS. The image predates the NTP and package repository changes. Enforcement requires separate connection tests and firewall logs.*

## Validation

The build notes record:

- Selected DNS, HTTPS and internal application connections.
- Selected blocked connections to private destinations.
- Management access after the final network correction and reboot.
- Five active Wazuh agents at the final checkpoint.

These observations support the tested paths. They do not establish that every source, destination and protocol combination has been validated.

A rule-table screenshot shows configuration intent. Endpoint results and matching firewall logs provide stronger evidence of enforcement.

## Validation Gaps

- Retain a current capture of the applied rules and alias definitions.
- Document a compact matrix of allowed and denied test flows.
- Review remaining rules on the former untagged LAN.
- Establish the IPv6 configuration and validate its isolation separately.

The historical flat-LAN screenshot is excluded because it does not represent the segmented baseline.

## Related Documentation

- [Infrastructure Architecture](architecture.md)
- [Network Design](network-design.md)
