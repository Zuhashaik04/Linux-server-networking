# DNS Configuration and Troubleshooting

Domain Name System (DNS) translates human-readable hostnames (`example.com`) into IP addresses (`A` for IPv4, `AAAA` for IPv6). When DNS fails, IP connectivity (`ping 192.168.56.20`) still works while `curl https://example.com` fails with `Could not resolve host`.

## DNS Resolution Flow on Ubuntu 22.04 / 24.04 LTS

1. An application calls the C library resolver (`getaddrinfo`).
2. `/etc/nsswitch.conf` controls lookup order (typically `files` `/etc/hosts`, then `dns`).
3. `/etc/resolv.conf` points to `nameserver 127.0.0.53` (the local `systemd-resolved` stub listener).
4. `systemd-resolved` forwards queries to the upstream DNS server learned via DHCP or Netplan.
5. Upstream recursive resolvers query Root -> TLD -> Authoritative nameservers and return the answer.

## Common DNS Record Types

| Record | Purpose |
| --- | --- |
| `A` | Maps a hostname to an IPv4 address |
| `AAAA` | Maps a hostname to an IPv6 address |
| `CNAME` | Alias pointing one hostname to another canonical hostname |
| `MX` | Mail exchange servers for a domain |
| `TXT` | Arbitrary text records (SPF, DKIM, domain verification) |
| `NS` | Authoritative nameservers for a zone |
| `PTR` | Reverse DNS mapping an IP back to a hostname |

## Practical Commands and Examples

### 1. Inspect `systemd-resolved` and `/etc/resolv.conf`

```bash
# Show per-interface DNS servers and search domains
resolvectl status

# Check where /etc/resolv.conf points
ls -l /etc/resolv.conf
cat /etc/resolv.conf
```

**Expected Output (Normal Ubuntu Stub Resolver):**

```text
nameserver 127.0.0.53
options edns0 trust-ad
```

### 2. Query Records with `dig` and `nslookup`

```bash
# Standard A record lookup using the system default resolver
dig example.com A

# Concise output showing only the resolved IP
dig +short example.com A

# Query a specific resolver directly (bypassing 127.0.0.53 to isolate stub issues)
dig @192.0.2.53 example.com A

# Query other record types
dig +short example.com MX
dig +short -x 192.0.2.10

# Interactive or one-shot lookup with nslookup
nslookup example.com
```

### 3. Common Failure Modes

- **`127.0.0.53` Stub Broken or `systemd-resolved` Stopped**: `dig example.com` times out against `127.0.0.53`, while `dig @<upstream-dns> example.com` succeeds. Check `systemctl status systemd-resolved`.
- **Empty or Broken `/etc/resolv.conf`**: Overwritten manually or dangling symlink; restore symlink to `/run/systemd/resolve/stub-resolv.conf` if using `systemd-resolved`.
- **`NXDOMAIN` vs. `SERVFAIL`**:
  - `NXDOMAIN`: The domain name does not exist (typo or missing DNS zone record).
  - `SERVFAIL`: The resolver reached an error or DNSSEC/upstream failure.
- **UDP/TCP Port 53 Blocked**: Outbound firewall blocking port `53` causes `;; connection timed out; no servers could be reached`.

> [!WARNING]
> **Editing `/etc/resolv.conf` Directly**
>
> On Ubuntu systems managed by `systemd-resolved` and Netplan, `/etc/resolv.conf` is a symlink managed dynamically. Direct edits may be overwritten on reboot or break `systemd-resolved`. Configure persistent nameservers in `/etc/netplan/*.yaml` instead.
