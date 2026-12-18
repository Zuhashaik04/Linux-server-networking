> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 04: UFW Firewall Blocking Authorized Application Traffic

## 2. Problem Description

A service listening on TCP port `8080` on `server2` (`192.168.56.20`) works when tested locally on `server2`, but connections from `server1` (`192.168.56.10`) hang and time out.

## 3. Symptoms

- `curl --connect-timeout 3 http://192.168.56.20:8080` on `server1` exits with `Connection timed out`.
- `nc -zv -w 3 192.168.56.20 8080` times out (no `Connection refused` `RST`).
- `curl http://127.0.0.1:8080` on `server2` itself returns `200 OK`.

## 4. Initial Investigation

1. Confirm the daemon on `server2` is listening on `0.0.0.0:8080` (not `127.0.0.1:8080`).
2. Inspect UFW rules and default incoming policy on `server2`.
3. Check kernel/UFW drop logs or run `tcpdump` to confirm packets arrive at `server2` and are dropped.

## 5. Commands Used

```bash
# On server1: confirm timeout behavior
nc -zv -w 3 192.168.56.20 8080

# On server2: verify socket bind address and UFW firewall rules
sudo ss -tulnp | grep 8080
sudo ./scripts/firewall_status.sh
sudo grep -i "UFW BLOCK" /var/log/ufw.log /var/log/syslog 2>/dev/null | tail -n 10
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ sudo ss -tulnp | grep 8080
tcp   LISTEN 0      128    0.0.0.0:8080    0.0.0.0:*    users:(("python3",pid=3102,fd=3))

$ sudo ufw status verbose
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)

To                         Action      From
--                         ------      ---
22/tcp                     ALLOW IN    Anywhere
8080/tcp                   DENY IN     Anywhere
```

## 7. Root Cause

UFW is active with `Default: deny (incoming)` and an explicit `DENY IN` rule for `8080/tcp` (or lacks an `ALLOW IN` rule for `8080/tcp`), silently dropping inbound `SYN` packets from `server1`.

## 8. Resolution

Allow TCP port `8080` specifically from the lab subnet (least privilege) and remove the conflicting deny rule if present:

```bash
# Check rule numbers first
sudo ufw status numbered

# Delete the blocking rule by number (example: rule #2)
sudo ufw delete 2

# Allow 8080/tcp only from the lab subnet 192.168.56.0/24
sudo ufw allow from 192.168.56.0/24 to any port 8080 proto tcp comment 'Allow lab app'
```

## 9. Verification

```bash
# On server2
sudo ufw status numbered

# On server1
nc -zv -w 3 192.168.56.20 8080
curl -I --connect-timeout 3 http://192.168.56.20:8080
```

## 10. Preventive Measures

- Review rule ordering (`sudo ufw status numbered`) whenever adding allow/deny rules—UFW evaluates rules top-to-bottom on first match.
- Use `./configurations/firewall/ufw-rules.sh` in dry-run mode first to verify rules before applying.

---

### Safe Lab Reproduction & Revert

- **Reproduce safely (on `server2`, keeping SSH `22/tcp` allowed):**
  ```bash
  sudo ufw allow 22/tcp
  sudo ufw --force enable
  sudo ufw deny 8080/tcp
  ```
- **Revert:**
  ```bash
  sudo ufw delete deny 8080/tcp
  ```
