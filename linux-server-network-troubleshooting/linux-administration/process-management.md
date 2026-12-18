# Linux Process Management

Understanding running processes, CPU/memory consumption, signals, and job control helps diagnose hung daemons and high server load.

## Key Concepts

- **PID and PPID**: Every process has a Process ID (`PID`) and a Parent Process ID (`PPID`).
- **Signals (`SIGTERM` vs. `SIGKILL`)**:
  - `kill <PID>` sends `SIGTERM` (signal `15`). This politely asks the process to flush buffers, close sockets/files cleanly, and exit.
  - `kill -9 <PID>` sends `SIGKILL` (signal `9`). The kernel terminates the process immediately without letting it clean up. It cannot be caught or ignored, so it risks corrupting open files or leaving stale lock/PID files. Always try `SIGTERM` first and reserve `SIGKILL` for truly frozen processes.

## Practical Commands and Examples

### 1. Listing and Searching Processes

```bash
# Snapshot of all processes with user, PID, %CPU, %MEM, and command
ps aux

# Full-format listing showing PPID relationships
ps -ef | grep sshd

# Find PIDs matching a name without grepping ps itself
pgrep -a sshd
```

### 2. Interactive Monitoring (`top` and `htop`)

```bash
# Standard built-in monitor (press 'q' to quit, 'P' sort CPU, 'M' sort Memory)
top

# Enhanced interactive monitor (install with: sudo apt install -y htop)
htop
```

### 3. Sending Signals Safely

```bash
# Step 1: Identify the exact PID first
pgrep -a python3

# Step 2: Request graceful shutdown (SIGTERM / 15)
kill 2418

# Step 3: Verify it exited; only use SIGKILL if it remains stuck
ps -p 2418
kill -9 2418
```

### 4. Background and Foreground Job Control

```bash
# Run a long command in the background
ping -c 60 192.168.56.10 > /tmp/lab-ping.log 2>&1 &

# List jobs started in the current shell
jobs -l

# Suspend a running foreground job with Ctrl+Z, then resume it in background
bg %1

# Bring job 1 back to the foreground
fg %1
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **`kill -9` on Databases or Stateful Services**
>
> Sending `SIGKILL` (`kill -9`) to databases (PostgreSQL, MySQL), package managers (`apt`/`dpkg`), or disk-writing workers can leave corrupted state or stale lock files. Use `systemctl stop <service>` or `kill -15 <PID>` first.

> [!CAUTION]
> **Blind `pkill` or `killall` Patterns**
>
> Running `sudo pkill -9 py` can terminate unrelated system Python scripts. Always preview matching processes with `pgrep -a <pattern>` before running `pkill`.

> [!WARNING]
> **Never Kill PID 1 or Kernel Threads**
>
> Sending signals as `root` to `PID 1` (`systemd`) or unintended negative PIDs (`kill -9 -1`) can crash the session or terminate all user processes at once.
