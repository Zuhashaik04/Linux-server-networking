# IP Addressing and Network Interfaces

Understanding IP addresses, subnet masks (CIDR notation), network interfaces, and gateways is essential before diagnosing any server connectivity issue.

## Key Concepts

- **Network Interface**: A physical or virtual NIC such as `lo` (loopback `127.0.0.1`), `enp0s3` (NAT interface in VirtualBox), `enp0s8` (Host-Only/Internal interface), or `ens5`/`eth0` (cloud VM).
- **IPv4 Address and CIDR Mask**: Written as `<address>/<prefix>`, e.g., `192.168.56.10/24`.
  - `/24` equals subnet mask `255.255.255.0` (first 24 bits identify the network `192.168.56.0`; last 8 bits identify hosts `.1`–`.254`).
  - `/16` equals `255.255.0.0`; `/32` identifies a single host.
- **RFC1918 Private Ranges vs. Documentation Ranges**:
  - Private lab networks: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`
  - Documentation examples (RFC 5737): `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`
- **Default Gateway**: The router IP on the local subnet where traffic is sent when the destination is outside the local subnet.

## Practical Commands and Examples

### 1. Inspect Interfaces and IP Addresses (`ip addr` and `hostname -I`)

```bash
# Compact one-line-per-interface summary
ip -br addr

# Full interface details (MAC address, MTU, IPv4/IPv6, state UP/DOWN)
ip addr show

# Print assigned IP addresses quickly
hostname -I
```

**Expected Output (Example):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
enp0s8           UP             192.168.56.10/24
```

### 2. Inspect Interface Link State and Statistics

```bash
# Check link status (UP, LOWER_UP, NO-CARRIER)
ip -br link

# Check for packet drops or RX/TX errors
ip -s link show enp0s8
```

If an interface shows `DOWN` or lacks `LOWER_UP`, verify the virtual cable/VirtualBox adapter or bring the link up (in a lab):

```bash
# View current routing table alongside interface IPs
ip route
```

### 3. Temporary vs. Persistent IP Configuration

> [!WARNING]
> Temporary `ip addr add` / `ip addr del` commands are lost on reboot and can interrupt your active SSH session if run on the management interface. Use Netplan (`sudo netplan try`) for persistent changes, as covered in [environment-setup.md](../docs/environment-setup.md).

```bash
# Read-only check: verify which source IP and route will reach a peer
ip route get 192.168.56.20
```
