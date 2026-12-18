# Command Reference

Quick reference of essential Ubuntu administration, networking, packet capture, and project diagnostic commands.

## 1. Linux System & User Administration

| Command | Purpose |
| --- | --- |
| `id <user>` / `getent passwd <user>` | Inspect UID, GID, and group memberships |
| `sudo adduser <user>` | Interactively create a user with home directory |
| `sudo usermod -aG sudo <user>` | Append user to `sudo` group (always keep `-a`) |
| `chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys` | Set required strict SSH directory/key permissions |
| `sudo chown user:group <path>` | Change file/directory owner and group |
| `ps aux` / `pgrep -a <name>` | List running processes or find PIDs by name |
| `kill <PID>` / `kill -9 <PID>` | Send `SIGTERM` (graceful) vs. `SIGKILL` (forced) |
| `systemctl status <service>` | Check service active/enabled state and recent logs |
| `sudo journalctl -u <service> -n 50 --no-pager` | Inspect the last 50 log entries for a unit |
| `sudo apt update && sudo apt install -y <pkg>` | Refresh package metadata and install packages |
| `df -h` / `free -h` | Check disk and memory usage |

## 2. Network Addressing, Routing & Connectivity

| Command | Purpose |
| --- | --- |
| `ip -br addr` | Compact list of network interfaces and IPs |
| `ip -br link` / `ip -s link` | Check link UP/DOWN status and RX/TX packet errors |
| `hostname -I` | Print assigned non-loopback IP addresses |
| `ip route` | Display kernel IPv4 routing table |
| `ip route get 8.8.8.8` | Show exact interface, gateway, and source IP for a destination |
| `ping -c 4 -W 2 <target>` | Test Layer 3 ICMP reachability with timeout |
| `traceroute -n <target>` / `tracepath -n <target>` | Trace network hops and path MTU without DNS delay |
| `curl -Iv --connect-timeout 5 <url>` | Test HTTP/HTTPS status, TLS, and response headers |
| `wget --spider -S <url>` | Check HTTP resource availability without downloading |

## 3. DNS, Sockets & Ports

| Command | Purpose |
| --- | --- |
| `resolvectl status` | Inspect `systemd-resolved` DNS servers per interface |
| `dig <domain> A` / `dig +short <domain>` | Query DNS records via configured resolver |
| `dig @<dns-ip> <domain>` | Query a specific DNS server directly (bypass stub `127.0.0.53`) |
| `nslookup <domain>` | Quick interactive/one-shot DNS lookup |
| `sudo ss -tulnp` | List all listening TCP/UDP sockets and owning processes |
| `sudo lsof -i TCP:80 -P -n` | Show process using a specific port |
| `nc -zv -w 3 <host> <port>` | Check whether a remote TCP port is open, refused, or timed out |

## 4. SSH, UFW & Packet Capture

| Command | Purpose |
| --- | --- |
| `sudo sshd -t` | Validate OpenSSH configuration syntax before reloading |
| `sudo systemctl reload ssh` | Gracefully reload SSH configuration without dropping sessions |
| `ssh -vvv user@host` | Debug SSH client key/auth negotiation verbosely |
| `sudo ufw status verbose` / `sudo ufw status numbered` | Inspect UFW policies and numbered rules |
| `sudo ufw allow 22/tcp` | Allow SSH before enabling UFW |
| `sudo ufw delete allow 80/tcp` | Remove a specific UFW allow rule |
| `sudo tcpdump -i enp0s8 -nn -c 50 -w cap.pcap` | Capture 50 packets on a lab interface to a `.pcap` file |
| `sudo tshark -i any -Y "dns or tcp.flags.syn == 1"` | Live CLI packet inspection with Wireshark display filters |

## 5. Project Diagnostic Scripts

| Script | Purpose |
| --- | --- |
| `./scripts/system_health_check.sh` | OS, kernel, uptime, CPU load, memory, and disk check |
| `./scripts/network_connectivity_check.sh` | ICMP ping, TCP port, and HTTP checks |
| `./scripts/dns_diagnostic.sh` | Active resolver display and domain lookup checks |
| `./scripts/port_scanner.sh --i-am-authorized -H 127.0.0.1 -p 22,80` | Rate-limited TCP port check for authorized lab hosts |
| `./scripts/disk_monitor.sh` | Filesystem threshold monitor (default 80%) |
| `./scripts/memory_monitor.sh` | RAM utilization threshold monitor (default 85%) |
| `./scripts/service_monitor.sh` | Systemd unit check (defaults: `ssh`, `ufw`) |
| `sudo ./scripts/firewall_status.sh` | Read-only UFW status and numbered rules |
| `./scripts/generate_diagnostic_report.sh` | Save full timestamped report in `reports/` |
