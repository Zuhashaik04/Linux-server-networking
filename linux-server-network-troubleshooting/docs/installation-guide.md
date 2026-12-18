# Installation Guide

Follow these steps on your Ubuntu 22.04 LTS or Ubuntu 24.04 LTS lab machine to install required tools and prepare the scripts.

## 1. Prerequisites

- Two Ubuntu 22.04 LTS or 24.04 LTS machines (VirtualBox VMs or cloud lab instances)—see [environment-setup.md](environment-setup.md).
- A non-root user account with `sudo` privileges.
- `git` installed (`sudo apt update && sudo apt install -y git`).

## 2. Clone the Repository

```bash
git clone https://github.com/<your-username>/linux-server-network-troubleshooting.git
cd linux-server-network-troubleshooting
```

## 3. Install Required System Packages

All required APT packages are documented in [requirements.txt](../requirements.txt). Install the core headless server packages on both `server1` and `server2`:

```bash
sudo apt update
sudo apt install -y openssh-server ufw dnsutils traceroute netcat-openbsd lsof curl tshark tcpdump
```

Optional packages (install `wireshark` on a GUI desktop/VM and `net-tools` only if legacy commands are needed):

```bash
sudo apt install -y wireshark net-tools
```

## 4. Make Scripts Executable

On Linux/macOS (or if cloned on Windows before copying to Linux), ensure all scripts have execute permissions:

```bash
chmod +x scripts/*.sh
chmod +x configurations/firewall/ufw-rules.sh
```

Verify permissions:

```bash
ls -l scripts/*.sh
```

**Expected Output (Example):**

```text
-rwxr-xr-x 1 labadmin labadmin 3890 Mar 15 09:00 scripts/system_health_check.sh
```

## 5. Review Shared Configuration

Inspect and customize [network-diagnostic.conf](../configurations/network/network-diagnostic.conf) for your lab IP addresses (for example, adding `192.168.56.20` to `PING_TARGETS` and `TCP_CHECK_TARGETS`):

```bash
nano configurations/network/network-diagnostic.conf
```

## 6. Quick Smoke Check

Run a read-only script with `--help` and execute `system_health_check.sh`:

```bash
./scripts/system_health_check.sh --help
./scripts/system_health_check.sh
```
