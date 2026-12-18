# Linux Service Management with systemd

Ubuntu 22.04 and 24.04 LTS use `systemd` as PID 1 to start, monitor, reload, and log background daemons.

## Core Concepts

- **Active vs. Enabled**:
  - `active` (`start`/`stop`): Whether the service is running right now.
  - `enabled` (`enable`/`disable`): Whether the service starts automatically at boot.
- **`reload` vs. `restart`**: `reload` asks the daemon to re-read configuration without dropping existing connections (when supported). `restart` stops and starts the process.
- **Ubuntu 24.04 SSH Socket Activation**: On Ubuntu 24.04 LTS, `ssh.socket` may listen on port 22 and spawn `ssh.service` on demand. Changing the SSH port requires updating `ssh.socket` as well as `/etc/ssh/sshd_config.d/`.

## Practical Commands and Examples

### 1. Inspecting Service State

```bash
# Detailed status, PID, memory, and recent log lines
systemctl status ssh

# Quick script-friendly checks (no sudo required)
systemctl is-active ssh
systemctl is-enabled ufw

# List all running services
systemctl list-units --type=service --state=running
```

**Expected Output (Example):**

```text
● ssh.service - OpenBSD Secure Shell server
     Loaded: loaded (/usr/lib/systemd/system/ssh.service; enabled; preset: enabled)
     Active: active (running) since Sun 2026-03-15 08:10:12 UTC; 2h 14min ago
```

### 2. Controlling Services

```bash
# Start or stop a service immediately
sudo systemctl start nginx
sudo systemctl stop nginx

# Gracefully reload configuration after validating syntax (e.g., sshd -t or nginx -t)
sudo sshd -t && sudo systemctl reload ssh

# Restart a service when reload is not supported
sudo systemctl restart systemd-resolved

# Enable at boot AND start immediately in one command
sudo systemctl enable --now ufw
```

### 3. Inspecting Service Logs with `journalctl`

```bash
# View recent logs for a specific unit without paging
journalctl -u ssh -n 50 --no-pager

# Follow live logs while testing a connection
sudo journalctl -u ssh -f

# Check logs since the last boot with error priority or higher
journalctl -u nginx -b -p err
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Stopping or Restarting `ssh` on a Remote Server Without Validation**
>
> Running `sudo systemctl stop ssh` over an SSH session cuts off remote access for new connections, and `sudo systemctl restart ssh` with an invalid `/etc/ssh/sshd_config` will fail to bring `sshd` back up. Always validate first with `sudo sshd -t`, keep a second active SSH session open, and prefer `sudo systemctl reload ssh`.

> [!WARNING]
> **Masking Critical Units (`systemctl mask`)**
>
> `systemctl mask <unit>` symlinks the unit to `/dev/null` so neither administrators nor dependencies can start it. Only mask a unit intentionally, and undo it with `sudo systemctl unmask <unit>`.
