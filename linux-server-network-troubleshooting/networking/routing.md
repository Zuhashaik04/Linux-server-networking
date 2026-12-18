# Linux Routing and Gateway Diagnostics

The kernel routing table determines which network interface and next-hop gateway are used to forward every outgoing packet.

## Key Concepts

- **Connected Subnet Route**: Automatically added when an IP/CIDR is assigned to an interface (e.g., `192.168.56.0/24 dev enp0s8 proto kernel scope link src 192.168.56.10`). Hosts in the same subnet communicate directly at Layer 2 without a router.
- **Default Gateway (`default via <IP>`)**: Used whenever no more specific route matches the destination IP (such as internet destinations).
- **Longest Prefix Match**: The kernel always prefers the most specific route (`/32` beats `/24`, `/24` beats `default` `/0`).

## Practical Commands and Examples

### 1. Inspect the Routing Table (`ip route`)

```bash
# Display the IPv4 routing table
ip route show

# Display the IPv6 routing table
ip -6 route show
```

**Expected Output (Example Dual-NIC Lab Server):**

```text
default via 10.0.2.2 dev enp0s3 proto dhcp src 10.0.2.15 metric 100
10.0.2.0/24 dev enp0s3 proto kernel scope link src 10.0.2.15 metric 100
192.168.56.0/24 dev enp0s8 proto kernel scope link src 192.168.56.10
```

### 2. Query Exact Route Selection (`ip route get`)

```bash
# Check which interface, gateway, and source IP the kernel picks for 8.8.8.8
ip route get 8.8.8.8

# Check route selection for the second lab server
ip route get 192.168.56.20
```

**Expected Output (Example):**

```text
8.8.8.8 via 10.0.2.2 dev enp0s3 src 10.0.2.15 uid 1000
```

### 3. Trace Path Hop-by-Hop (`traceroute`)

```bash
# Trace without DNS lookups (-n) to avoid slow reverse-DNS delays
traceroute -n 192.0.2.10
```

If `ip route` shows no `default via ...` line, external traffic fails immediately with `Network is unreachable`.

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Deleting or Replacing the Default Route Remotely**
>
> Running `sudo ip route del default` or `sudo ip route replace default ...` on a remote cloud/SSH server immediately breaks your SSH connection if the new gateway is unreachable. Always make persistent routing edits via Netplan and test with `sudo netplan try`.
