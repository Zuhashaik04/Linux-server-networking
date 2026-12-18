# Ubuntu Package Management with APT

Ubuntu 22.04 and 24.04 LTS manage `.deb` software packages through APT (`apt`, `apt-cache`, `dpkg`).

## Practical Commands and Examples

### 1. Refreshing Package Metadata and Inspecting Packages

```bash
# Download the latest package index from configured repositories
sudo apt update

# List packages that have newer versions available (read-only)
apt list --upgradable

# Check installed version and repository candidate for a package
apt policy openssh-server

# Search for a package or view details
apt search netcat-openbsd
apt show dnsutils
```

### 2. Installing and Removing Packages

```bash
# Install diagnostic tools needed for this repository
sudo apt install -y dnsutils traceroute netcat-openbsd lsof curl tshark tcpdump

# Remove a package while keeping its configuration files in /etc
sudo apt remove net-tools

# Verify which package owns a specific file or command
dpkg -S /usr/bin/dig
```

### 3. Upgrading Packages in a Lab

```bash
# Upgrade installed packages without removing existing packages
sudo apt upgrade

# Full upgrade (may install new dependencies or remove conflicting packages)
sudo apt full-upgrade

# Clean unused auto-installed dependencies after testing
sudo apt autoremove
```

## Risk of `apt upgrade` on Production Servers

While regular patching is essential for security, running an unreviewed `sudo apt upgrade` directly on a live production machine carries operational risks:

1. **Unexpected Service Restarts**: Upgrading libraries such as `openssl`, `libc6`, or `openssh-server` can restart running services and drop active client connections.
2. **Configuration File Prompts**: If `/etc/ssh/sshd_config` or an application config was modified locally, `dpkg` may pause for an interactive prompt or overwrite defaults if forced.
3. **Behavioral or ABI Changes**: Kernel updates require a reboot to take effect, and minor dependency updates can trigger incompatibilities in pinned workloads.
4. **Best Practice**: Test upgrades on a staging/lab VM first, snapshot or back up critical configs, check `apt list --upgradable`, and schedule maintenance windows.

## Risky Commands (Read Before Running)

> [!CAUTION]
> **`apt purge` Deletes Configuration Files**
>
> `sudo apt purge <package>` deletes both the binaries and `/etc` configuration files. Use `apt remove` if you might need your configs later, or back up `/etc/<service>` first.

> [!CAUTION]
> **Interrupting `apt` or `dpkg` Mid-Transaction**
>
> Killing `apt` with `Ctrl+C` or `kill -9` while unpacking packages can leave `dpkg` in a broken state (`dpkg --configure -a` is then required). Also avoid `sudo apt-get -y --force-yes` or adding untrusted third-party PPAs on production hosts.
