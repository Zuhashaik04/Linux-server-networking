# TCP/IP Basics and Layer-by-Layer Connectivity Troubleshooting

Effective network troubleshooting moves systematically from the local host outward, isolating whether a failure is at the link, IP/routing, transport (TCP/UDP), DNS, or application layer.

## Layer-by-Layer Diagnostic Model

| Layer | Question to Ask | Primary Tools |
| --- | --- | --- |
| **1–2: Link / Interface** | Is the NIC `UP` with `LOWER_UP` and no drops? | `ip -br link`, `ip -s link` |
| **3: IP & Routing (ICMP)** | Does the host have an IP, route, and gateway reachability? | `ip addr`, `ip route`, `ping`, `traceroute`, `tracepath` |
| **4: Transport (TCP/UDP)** | Is the port open, filtered, or closed? | `ss -tulnp`, `nc -zv`, `lsof -i` |
| **7: DNS & Application** | Does name resolution work, and does HTTP respond? | `dig`, `nslookup`, `curl -Iv`, `wget --spider` |

## Practical Commands and Examples

### 1. ICMP Reachability (`ping`)

Always test from closest to farthest: loopback -> local IP -> default gateway -> peer server -> external IP.

```bash
# 1. Test local TCP/IP stack
ping -c 3 127.0.0.1

# 2. Test local gateway or peer VM (with a 2-second timeout per packet)
ping -c 4 -W 2 192.168.56.20
```

> **Note:** Many cloud security groups and firewalls block ICMP (`ping`) while allowing TCP (`22`, `80`, `443`). A failed `ping` does not always mean a host is down—verify with TCP (`nc -zv` or `curl`).

### 2. Path Tracing (`traceroute` and `tracepath`)

```bash
# Trace hops using traceroute (shows where packets stop or latency spikes)
traceroute -n 192.0.2.10

# Built-in alternative requiring no root and showing Path MTU
tracepath -n 192.0.2.10
```

### 3. Application Layer Testing (`curl` and `wget`)

```bash
# Inspect HTTP status, response headers, and TLS handshake details
curl -Iv --connect-timeout 5 https://example.com

# Check an internal lab web service on Server 2
curl -i --connect-timeout 3 http://192.168.56.20:80

# Non-destructive check with wget (--spider does not save a file)
wget --spider -S --timeout=5 https://example.com
```

**Expected Output Snippet (`curl -I` Example):**

```text
HTTP/2 200
content-type: text/html; charset=UTF-8
```

### 4. Interpreting Common `curl` Failures

- `Could not resolve host`: DNS resolution failure (check `dig` and `/etc/resolv.conf`).
- `Connection refused`: Host is reachable, but no daemon is listening on that port (or firewall sent `REJECT`).
- `Connection timed out`: Packets are being silently dropped (firewall `DROP`, security group, or missing route).
