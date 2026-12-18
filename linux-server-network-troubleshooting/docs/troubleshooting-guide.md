# Structured Troubleshooting Guide

Effective server troubleshooting avoids guessing and follows a repeatable, bottom-up workflow (visualized in [troubleshooting-workflow.mmd](../diagrams/troubleshooting-workflow.mmd)).

## Step-by-Step Troubleshooting Workflow

1. **Problem Reported & Initial Diagnosis**:
   - Clarify what changed recently (Netplan edit, `sshd_config`, UFW rule, package upgrade) and whether the failure affects one host or all hosts.
   - Run `./scripts/system_health_check.sh` to rule out CPU saturation, out-of-memory, or a 100%-full disk.
2. **Check Network Connectivity (Layer 1–3)**:
   - Run `ip -br link` and `ip -br addr` to verify interfaces are `UP` with expected IPs.
   - Test `ping -c 3 127.0.0.1`, then the peer/gateway IP (`ping -c 3 192.168.56.20`).
3. **Check DNS Resolution**:
   - Run `./scripts/dns_diagnostic.sh` or `dig example.com`.
   - Compare `dig example.com` (via `127.0.0.53`) against `dig @<upstream-dns> example.com` to isolate `systemd-resolved` stub issues.
4. **Check Routing**:
   - Run `ip route` and `ip route get 8.8.8.8` (or your peer IP) to confirm the correct interface and default gateway are selected.
   - Use `traceroute -n <target>` to locate where packets stop.
5. **Check Firewall Rules**:
   - Run `sudo ./scripts/firewall_status.sh` (`sudo ufw status verbose`) on the target host.
   - On AWS EC2, check Security Group inbound/outbound rules and Network ACLs as well.
6. **Check Services & Sockets**:
   - Run `./scripts/service_monitor.sh` and `sudo ss -tulnp`.
   - Distinguish `127.0.0.1:<port>` (loopback-only) from `0.0.0.0:<port>` (network-accessible).
   - Inspect unit logs with `sudo journalctl -u <service> -n 50 --no-pager`.
7. **Apply Resolution, Verify, and Document**:
   - Back up configs before editing, validate syntax (`sshd -t`, `nginx -t`, `netplan try`), verify end-to-end connectivity, and archive a report via `./scripts/generate_diagnostic_report.sh`.

## Simulated Incident Scenarios

Practice applying this workflow across all seven documented scenarios in `troubleshooting/`:

- [Incident 01: DNS Resolution Failure](../troubleshooting/incident-01-dns-resolution-failure.md)
- [Incident 02: SSH Connection Failure](../troubleshooting/incident-02-ssh-connection-failure.md)
- [Incident 03: Network Connectivity Failure](../troubleshooting/incident-03-network-connectivity-failure.md)
- [Incident 04: Firewall Blocking Traffic](../troubleshooting/incident-04-firewall-blocking-traffic.md)
- [Incident 05: Web Server Unreachable](../troubleshooting/incident-05-web-server-unreachable.md)
- [Incident 06: High Disk Utilization](../troubleshooting/incident-06-high-disk-usage.md)
- [Incident 07: Linux Service Failure](../troubleshooting/incident-07-service-failure.md)
