> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 06: High Disk Utilization Alert on Root Filesystem

## 2. Problem Description

Automated checks report that the root filesystem (`/`) on `server1` has crossed the 80% warning threshold, threatening package installations, log writes, and service stability.

## 3. Symptoms

- `./scripts/disk_monitor.sh` exits with code `1` and flags `/` with `[WARN]`.
- `apt update` or application writes fail with `No space left on device` if usage reaches 100%.

## 4. Initial Investigation

1. Check mounted filesystems (`df -h`) and inode usage (`df -i`).
2. Identify the largest top-level directories under `/` and `/var` without crossing filesystems (`du -xh --max-depth=1`).
3. Check `journalctl --disk-usage` and look for oversized log or temporary files.

## 5. Commands Used

```bash
./scripts/disk_monitor.sh -t 80
df -h
df -i
sudo du -xh --max-depth=1 /var | sort -h
sudo find /var/log /tmp -type f -size +100M -exec ls -lh {} + 2>/dev/null
journalctl --disk-usage
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ ./scripts/disk_monitor.sh -t 80
=== Disk Utilization Monitor (threshold: 80%) ===
Filesystem                Size     Used     Avail    Use%   Mounted on
/dev/sda1                 20G      17G      2.0G     89%    / [WARN]

[WARNING] 1 filesystem(s) at or above 80%.
```

```text
$ sudo find /var/log /tmp -type f -size +100M -exec ls -lh {} +
-rw-r--r-- 1 root root 4.2G Mar 15 11:30 /var/log/lab-debug.log
```

## 7. Root Cause

An unrotated debug file (`/var/log/lab-debug.log`, 4.2 GiB) and large `systemd` journal archives accumulated in `/var/log`, driving `/` to 89% capacity.

## 8. Resolution

1. Confirm whether any process currently holds `/var/log/lab-debug.log` open:
   ```bash
   sudo lsof /var/log/lab-debug.log
   ```
2. Safely reclaim space without breaking open file descriptors:
   - If open by a running service, truncate safely rather than deleting:
     ```bash
     sudo truncate -s 0 /var/log/lab-debug.log
     ```
   - Vacuum oversized `systemd` journals safely:
     ```bash
     sudo journalctl --vacuum-size=200M
     ```
   - Remove verified temporary lab test artifacts in `/tmp`:
     ```bash
     sudo rm -f /tmp/lab-disk-test.img
     ```

## 9. Verification

```bash
./scripts/disk_monitor.sh -t 80
df -h /
```

Confirm `/` drops well below 80% and `disk_monitor.sh` exits `0` (`[OK]`).

## 10. Preventive Measures

- Configure `/etc/logrotate.d/` policies for custom application logs and cap `SystemMaxUse` in `/etc/systemd/journald.conf`.
- Run `./scripts/disk_monitor.sh` regularly via cron or monitoring hooks.

---

### Safe Lab Reproduction & Revert

> [!WARNING]
> Leave at least several gigabytes free on `/` when creating a test file in your lab VM; never fill `/` to 100%.

- **Reproduce safely (create a temporary 1 GiB file in `/tmp` and test with a custom threshold):**
  ```bash
  fallocate -l 1G /tmp/lab-disk-test.img
  ./scripts/disk_monitor.sh -t 50
  ```
- **Revert:**
  ```bash
  rm -f /tmp/lab-disk-test.img
  ```
