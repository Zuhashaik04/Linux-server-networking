> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 05: Web Server Unreachable from Client / Peer Server

## 2. Problem Description

An Nginx web service on `server2` (`192.168.56.20`) is unreachable from `server1` (`192.168.56.10`), even though `ping 192.168.56.20` and SSH (`port 22`) work normally.

## 3. Symptoms

- `curl -I http://192.168.56.20` from `server1` fails with `Failed to connect to 192.168.56.20 port 80: Connection refused`.
- `nc -zv 192.168.56.20 80` fails immediately with `Connection refused`.
- `./scripts/network_connectivity_check.sh --tcp "192.168.56.20:80"` returns exit code `1`.

## 4. Initial Investigation

1. Differentiate `Connection refused` (service not listening on target IP:port) from `Connection timed out` (firewall drop).
2. On `server2`, inspect listening sockets with `ss -tulnp` and check the web server configuration.
3. Verify UFW allows `80/tcp` once the socket is bound properly.

## 5. Commands Used

```bash
# On server1: test HTTP and TCP port 80
curl -Iv --connect-timeout 3 http://192.168.56.20:80
nc -zv -w 3 192.168.56.20 80

# On server2: check web service status, listening address, and firewall
systemctl status nginx
sudo ss -tulnp | grep ':80'
sudo ufw status
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ sudo ss -tulnp | grep ':80'
tcp   LISTEN 0      511    127.0.0.1:80    0.0.0.0:*    users:(("nginx",pid=1820,fd=6))
```

*(Notice `127.0.0.1:80` instead of `0.0.0.0:80`: the web server is only accepting local loopback connections.)*

## 7. Root Cause

The Nginx site configuration `/etc/nginx/sites-available/default` had `listen 127.0.0.1:80;` instead of `listen 80;`, preventing external interfaces (`192.168.56.20`) from accepting HTTP connections.

## 8. Resolution

1. Back up the site config and update `listen 127.0.0.1:80;` to `listen 80;`:
   ```bash
   sudo cp /etc/nginx/sites-available/default /etc/nginx/sites-available/default.bak
   sudo sed -i 's/listen 127\.0\.0\.1:80;/listen 80;/g' /etc/nginx/sites-available/default
   ```
2. Validate configuration syntax before reloading:
   ```bash
   sudo nginx -t
   ```
3. Reload Nginx and ensure UFW permits `80/tcp`:
   ```bash
   sudo systemctl reload nginx
   sudo ufw allow 80/tcp comment 'Allow HTTP'
   ```

## 9. Verification

```bash
# On server2: verify 0.0.0.0:80 is listening
sudo ss -tulnp | grep ':80'

# On server1: verify HTTP 200 response
curl -I --connect-timeout 3 http://192.168.56.20:80
```

## 10. Preventive Measures

- Always verify bind addresses (`0.0.0.0` vs. `127.0.0.1`) with `sudo ss -tulnp` after configuring a service.
- Run `sudo nginx -t` before every `systemctl reload nginx`.

---

### Safe Lab Reproduction & Revert

- **Reproduce safely (on `server2`, assuming `nginx` is installed):**
  ```bash
  sudo cp /etc/nginx/sites-available/default /tmp/nginx-default.labbak
  sudo sed -i 's/listen 80;/listen 127.0.0.1:80;/g' /etc/nginx/sites-available/default
  sudo nginx -t && sudo systemctl reload nginx
  ```
- **Revert:**
  ```bash
  sudo cp /tmp/nginx-default.labbak /etc/nginx/sites-available/default
  sudo nginx -t && sudo systemctl reload nginx
  ```
