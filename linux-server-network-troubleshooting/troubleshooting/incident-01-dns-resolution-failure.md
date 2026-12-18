> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 01: DNS Resolution Failure on Linux Server 1

## 2. Problem Description

An Ubuntu lab server (`server1`, `192.168.56.10`) can reach external and peer IP addresses directly using `ping`, but any command relying on domain names (`curl`, `apt update`, `dig`) fails.

## 3. Symptoms

- `curl https://example.com` fails immediately with `Could not resolve host: example.com`.
- `ping -c 2 192.168.56.20` succeeds, confirming IP/Layer 3 connectivity works.
- `dig example.com` times out or returns `connection timed out; no servers could be reached`.

## 4. Initial Investigation

1. Verify IP connectivity vs. name resolution to isolate DNS.
2. Inspect `/etc/resolv.conf` and `resolvectl status` to see which nameserver is configured.
3. Check whether `systemd-resolved` is active and whether querying an upstream DNS server directly succeeds.

## 5. Commands Used

```bash
# Confirm Layer 3 IP connectivity works
ping -c 2 192.168.56.20

# Run the repository DNS diagnostic script
./scripts/dns_diagnostic.sh

# Inspect stub resolver and service status
ls -l /etc/resolv.conf
cat /etc/resolv.conf
systemctl status systemd-resolved
resolvectl status
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ ./scripts/dns_diagnostic.sh
=== DNS Diagnostic Check ===
--- Active Resolver Configuration ---
Nameservers in /etc/resolv.conf:
nameserver 192.0.2.254

--- Domain Resolution Tests (timeout=3s) ---
  [FAIL] example.com failed to resolve (exit=9)
         Detail: ;; connection timed out; no servers could be reached
```

```text
$ systemctl is-active systemd-resolved
inactive
```

## 7. Root Cause

`/etc/resolv.conf` was replaced with a static file pointing to an unreachable nameserver (`192.0.2.254`) while `systemd-resolved` was stopped, breaking local DNS stub resolution (`127.0.0.53`).

## 8. Resolution

1. Back up the broken `/etc/resolv.conf`:
   ```bash
   sudo cp /etc/resolv.conf /etc/resolv.conf.bak
   ```
2. Start and enable `systemd-resolved`:
   ```bash
   sudo systemctl enable --now systemd-resolved
   ```
3. Restore the standard Ubuntu symlink to the `systemd-resolved` stub file:
   ```bash
   sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
   ```

## 9. Verification

```bash
resolvectl status
dig +short example.com A
./scripts/dns_diagnostic.sh
```

Confirm `[PASS]` for `example.com` and `example.org` with exit code `0`.

## 10. Preventive Measures

- Never overwrite `/etc/resolv.conf` manually on Netplan/`systemd-resolved` hosts; manage nameservers in `/etc/netplan/*.yaml`.
- Monitor `systemd-resolved` with `./scripts/service_monitor.sh --services "ssh ufw systemd-resolved"`.

---

### Safe Lab Reproduction & Revert

> [!WARNING]
> Run only on an isolated lab VM while keeping console or local SSH access by IP.

- **Reproduce safely:**
  ```bash
  sudo cp -P /etc/resolv.conf /tmp/resolv.conf.labbak
  sudo rm /etc/resolv.conf
  echo "nameserver 192.0.2.254" | sudo tee /etc/resolv.conf
  ```
- **Revert:**
  ```bash
  sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
  sudo systemctl restart systemd-resolved
  ```
