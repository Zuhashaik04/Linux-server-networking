# Script & Lab Testing Guide

Use this guide on your **Ubuntu 22.04 / 24.04 LTS** lab machine to verify syntax, permissions, exit codes, and safety controls for every script in the repository.

## 1. Static Syntax & Lint Verification

Run these non-destructive checks after cloning or editing any `.sh` file:

```bash
# Verify execute bits are set
chmod +x scripts/*.sh configurations/firewall/ufw-rules.sh

# Check Bash syntax on every script
for s in scripts/*.sh configurations/firewall/ufw-rules.sh; do
    bash -n "$s" && echo "SYNTAX OK: $s"
done

# Optional: run ShellCheck if installed (sudo apt install -y shellcheck)
shellcheck scripts/*.sh configurations/firewall/ufw-rules.sh
```

## 2. Verify `--help` and Exit Code `2` (Usage Errors)

Every script must print usage help and exit `0` on `--help`, and exit `2` on invalid flags:

```bash
for s in scripts/*.sh configurations/firewall/ufw-rules.sh; do
    "$s" --help >/dev/null && echo "HELP OK: $s"
    "$s" --invalid-flag-test 2>/dev/null
    echo "INVALID FLAG EXIT ($s): $? (expected 2)"
done
```

## 3. Script-by-Script Functional Verification

### `system_health_check.sh`
```bash
./scripts/system_health_check.sh
echo "Exit code: $?"  # Expect 0 on a healthy lab VM

# Test threshold warning (force warning by setting disk threshold to 1%)
./scripts/system_health_check.sh --disk-warn 1
echo "Exit code: $?"  # Expect 1
```

### `network_connectivity_check.sh`
```bash
# Test against loopback and lab peer
./scripts/network_connectivity_check.sh --ping "127.0.0.1" --tcp "127.0.0.1:22" --http "https://example.com"

# Test failure exit code (1) using unreachable TEST-NET-1 documentation IP
./scripts/network_connectivity_check.sh --ping "192.0.2.1" --tcp "127.0.0.1:65432" --http "http://127.0.0.1:65432" --timeout 1 --count 1
echo "Exit code: $?"  # Expect 1
```

### `dns_diagnostic.sh`
```bash
./scripts/dns_diagnostic.sh --domains "example.com example.org"

# Test failure exit code (1) using a nonexistent domain
./scripts/dns_diagnostic.sh --domains "nonexistent.invalid" --timeout 1
echo "Exit code: $?"  # Expect 1
```

### `port_scanner.sh` (Authorization & Rate-Limit Checks)
```bash
# 1. Confirm script refuses to run without --i-am-authorized (expect exit 2)
./scripts/port_scanner.sh -H 127.0.0.1 -p 22
echo "Exit code without auth flag: $?"

# 2. Confirm non-RFC1918 target without allowlist is denied (expect exit 1)
./scripts/port_scanner.sh --i-am-authorized -H 192.0.2.10 -p 22
echo "Exit code for unapproved IP: $?"

# 3. Authorized scan on localhost
./scripts/port_scanner.sh --i-am-authorized -H 127.0.0.1 -p 22,80,443
echo "Exit code: $?"  # Expect 0
```

### `disk_monitor.sh` & `memory_monitor.sh`
```bash
./scripts/disk_monitor.sh --threshold 80
./scripts/disk_monitor.sh --threshold 1   # Expect exit 1 warning

./scripts/memory_monitor.sh --threshold 85
./scripts/memory_monitor.sh --threshold 1 # Expect exit 1 warning
```

### `service_monitor.sh`
```bash
./scripts/service_monitor.sh --services "ssh ufw"
./scripts/service_monitor.sh --services "nonexistent-lab-svc" # Expect exit 1
```

### `firewall_status.sh` & `ufw-rules.sh`
```bash
# Non-root handling (graceful guidance when run without sudo)
./scripts/firewall_status.sh

# Full check with sudo
sudo ./scripts/firewall_status.sh

# Dry-run UFW rule preview (safe, makes zero changes)
./configurations/firewall/ufw-rules.sh --allow-web
```

### `generate_diagnostic_report.sh`
```bash
./scripts/generate_diagnostic_report.sh
ls -la reports/
# Review generated report and confirm git status does NOT list it as untracked
git status
```
