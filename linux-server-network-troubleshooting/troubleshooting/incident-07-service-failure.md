> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 07: Linux Service Failure After Configuration Edit

## 2. Problem Description

After editing a configuration file for a monitored daemon (such as `nginx` or `ssh`) on `server2`, the service fails to start or reload, and `./scripts/service_monitor.sh` reports an inactive/failed state.

## 3. Symptoms

- `./scripts/service_monitor.sh --services "ssh ufw nginx"` exits with code `1` and marks `nginx` as `failed`.
- `systemctl is-active nginx` returns `failed` or `inactive`.
- Clients connecting to the service receive `Connection refused`.

## 4. Initial Investigation

1. Check `systemctl status <service>` for the exit code and failing unit line.
2. Read detailed service logs using `journalctl -u <service> -n 50 --no-pager`.
3. Run the service's built-in configuration syntax validator (`nginx -t` or `sshd -t`).

## 5. Commands Used

```bash
./scripts/service_monitor.sh --services "ssh ufw nginx"
systemctl status nginx --no-pager
sudo journalctl -u nginx -n 30 --no-pager
sudo nginx -t
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ ./scripts/service_monitor.sh --services "ssh ufw nginx"
=== Service Status Monitor ===
Service              Active         Enabled        Note
ssh                  active         enabled        Running
ufw                  active         enabled        Running
nginx                failed         enabled        Check logs: journalctl -u nginx -n 50 --no-pager
```

```text
$ sudo nginx -t
nginx: [emerg] unknown directive "servr_name" in /etc/nginx/sites-enabled/default:24
nginx: configuration file /etc/nginx/nginx.conf test failed
```

## 7. Root Cause

A typo (`servr_name` instead of `server_name`) or missing semicolon in `/etc/nginx/sites-enabled/default` caused `nginx` to abort on startup/restart without configuration validation.

## 8. Resolution

1. Correct the syntax error in `/etc/nginx/sites-available/default` (or restore from the `.bak` backup).
2. Validate configuration syntax **before** starting the service:
   ```bash
   sudo nginx -t
   ```
3. Start the service once validation succeeds:
   ```bash
   sudo systemctl start nginx
   ```

## 9. Verification

```bash
systemctl status nginx --no-pager
./scripts/service_monitor.sh --services "ssh ufw nginx"
sudo ss -tulnp | grep ':80'
```

Confirm all monitored services show `active` and the script exits `0`.

## 10. Preventive Measures

- Always back up configs before editing (`sudo cp file file.bak`).
- Always run syntax validation (`sudo nginx -t`, `sudo sshd -t`, `sudo netplan try`) before applying/reloading services.
- Keep a second SSH terminal open whenever modifying `sshd` or networking units.

---

### Safe Lab Reproduction & Revert

> [!WARNING]
> Practice syntax-error diagnosis on a non-critical lab service such as `nginx` (never intentionally break `ssh` without console access).

- **Reproduce safely (on `server2` with `nginx` installed):**
  ```bash
  sudo cp /etc/nginx/sites-available/default /tmp/nginx-default.labbak
  echo "invalid_lab_directive;" | sudo tee -a /etc/nginx/sites-available/default
  sudo systemctl restart nginx
  ```
- **Revert:**
  ```bash
  sudo cp /tmp/nginx-default.labbak /etc/nginx/sites-available/default
  sudo nginx -t && sudo systemctl restart nginx
  ```
