# Port Management and Socket Diagnostics

Checking which sockets are listening locally and whether a remote TCP port is open, refused, or timed out quickly separates application issues from firewall drops.

## Listening vs. Established vs. Failure States

- **`LISTEN`**: A server daemon (e.g., `sshd` on `0.0.0.0:22` or `nginx` on `*:80`) is actively waiting for incoming connections.
  - Note: Binding to `127.0.0.1:8080` accepts **local-only** connections; binding to `0.0.0.0:8080` or `[::]:8080` accepts **remote** connections.
- **`ESTAB` (`ESTABLISHED`)**: An active, completed TCP connection between client and server.
- **`Connection refused` (TCP `RST`)**: Packets reached the destination host, and either no service is listening on that port or a firewall actively sent a `REJECT` (`RST`/ICMP unreachable).
- **`Connection timed out` (No Response)**: Packets were sent, but no `SYN-ACK` or `RST` came back. Typically caused by a firewall `DROP` rule, cloud security group, or broken return route.

## Practical Commands and Examples

### 1. Inspect Listening Sockets with `ss`

```bash
# Show all listening TCP (-t) and UDP (-u) sockets (-l) with numeric ports (-n) and process info (-p)
sudo ss -tulnp

# Show established TCP connections
ss -tnp state established

# Filter for a specific port (e.g., SSH port 22 or HTTP port 80)
sudo ss -tulnp '( sport = :22 or sport = :80 )'
```

**Expected Output (Example):**

```text
Netid State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
tcp   LISTEN 0      128          0.0.0.0:22        0.0.0.0:*     users:(("sshd",pid=912,fd=3))
tcp   LISTEN 0      511          0.0.0.0:80        0.0.0.0:*     users:(("nginx",pid=1140,fd=6))
```

### 2. Inspect Open Network Files with `lsof`

```bash
# List all processes with open network sockets
sudo lsof -i -P -n

# Find which process is holding TCP port 80
sudo lsof -i TCP:80 -P -n
```

### 3. Test Remote TCP Port Reachability with `nc`

```bash
# Zero-I/O scan (-z) with verbose output (-v) and 3-second timeout (-w 3)
nc -zv -w 3 192.168.56.20 22
nc -zv -w 3 192.168.56.20 80
```

**Expected Output Comparison:**

```text
# Open port:
Connection to 192.168.56.20 22 port [tcp/ssh] succeeded!

# Closed port (no service listening):
nc: connect to 192.168.56.20 port 80 (tcp) failed: Connection refused

# Filtered/dropped port (firewall DROP):
nc: connect to 192.168.56.20 port 80 (tcp) failed: Connection timed out
```
