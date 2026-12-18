# Linux Log Management and Inspection

Logs are the primary source of truth when diagnosing service crashes, failed SSH logins, firewall drops, and kernel hardware or link issues.

## Key Log Sources on Ubuntu 22.04 / 24.04 LTS

| Source | Purpose |
| --- | --- |
| `journalctl` | Structured `systemd` journal covering services, boot messages, and kernel logs |
| `/var/log/syslog` | General system and daemon activity (when `rsyslog` is installed) |
| `/var/log/auth.log` | SSH logins, `sudo` usage, PAM authentication successes and failures |
| `dmesg` | Kernel ring buffer (network link up/down, disk I/O errors, OOM killer) |
| `/var/log/ufw.log` | UFW firewall `BLOCK` / `ALLOW` packet log entries (when logging is enabled) |

> **Note:** On minimal Ubuntu 24.04 cloud images, `rsyslog` may not be installed by default, making `journalctl` the primary log source unless `rsyslog` is added.

## Practical Commands and Examples

### 1. Querying the Systemd Journal (`journalctl`)

```bash
# Follow live system logs in real time
sudo journalctl -f

# View logs for a specific service
sudo journalctl -u ssh -n 40 --no-pager

# Filter by time window and priority (err, warning, info)
sudo journalctl --since "30 minutes ago" -p warning

# View logs from the current boot only
sudo journalctl -b
```

### 2. Inspecting Authentication and System Text Logs

```bash
# Check recent SSH and sudo authentication events
sudo tail -n 50 /var/log/auth.log

# Search for failed SSH logins
sudo grep -i "Failed password\|Invalid user" /var/log/auth.log | tail -n 20

# Inspect general system messages
sudo tail -n 50 /var/log/syslog
```

### 3. Inspecting Kernel Messages (`dmesg`)

```bash
# Print kernel ring buffer with human-readable timestamps
sudo dmesg -T | tail -n 40

# Filter for network interface link changes or Out-Of-Memory events
sudo dmesg -T | grep -iE "eth0|enp|link|oom|killed process"
```

### 4. Managing Journal Disk Usage Safely

```bash
# Check how much disk space journald logs currently consume
journalctl --disk-usage

# Safely reclaim space by keeping only the last 7 days (or 200M)
sudo journalctl --vacuum-time=7d
sudo journalctl --vacuum-size=200M
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Never Delete Open Log Files with `rm -rf /var/log/*`**
>
> Deleting files directly under `/var/log` removes required subdirectories and **does not free disk space** while a daemon still holds the deleted file descriptor open. If an emergency log file fills disk, truncate it safely with `sudo truncate -s 0 /var/log/<file>.log` after confirming what filled it, or configure `logrotate` and `journalctl --vacuum-size`.
