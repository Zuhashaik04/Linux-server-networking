# Linux File Permissions and Ownership

Every file and directory on Linux has an owner, a group, and three permission sets: **user (`u`)**, **group (`g`)**, and **others (`o`)**. Misconfigured permissions are a frequent cause of SSH login failures and web server `403 Forbidden` errors.

## Permission Model

| Symbol | Octal | File Meaning | Directory Meaning |
| --- | --- | --- | --- |
| `r` | `4` | Read file contents | List directory entries (`ls`) |
| `w` | `2` | Modify or truncate file | Create, rename, or delete entries inside |
| `x` | `1` | Execute as program/script | Traverse (`cd`) into the directory |

Common octal presets:
- `755` (`rwxr-xr-x`): Executable scripts and standard directories
- `644` (`rw-r--r--`): Configuration files, documentation, and web assets
- `700` (`rwx------`): Private directories such as `~/.ssh`
- `600` (`rw-------`): Private keys (`~/.ssh/id_ed25519`), `authorized_keys`, and secrets

## Practical Commands and Examples

### 1. Inspecting Permissions and Ownership

```bash
ls -la scripts/
ls -ld ~/.ssh
```

**Expected Output (Example):**

```text
-rwxr-xr-x 1 labadmin labadmin 4120 Mar 15 10:12 system_health_check.sh
drwx------ 2 labadmin labadmin 4096 Mar 15 09:40 /home/labadmin/.ssh
```

### 2. Changing Permissions (`chmod`)

**Symbolic mode** changes specific bits without altering others:

```bash
# Make all project scripts executable for owner, group, and others
chmod +x scripts/*.sh

# Remove write permission for group and others on a shared config
chmod go-w configurations/network/network-diagnostic.conf

# Set exact permissions on SSH keys
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

**Octal mode** sets all three permission triads explicitly:

```bash
chmod 755 scripts/system_health_check.sh
chmod 644 configurations/network/network-diagnostic.conf
chmod 600 ~/.ssh/id_ed25519
```

### 3. Changing Ownership (`chown` and `chgrp`)

```bash
# Change file owner only
sudo chown www-data /var/www/html/index.html

# Change both owner and group
sudo chown www-data:www-data /var/www/html/index.html

# Change only the group ownership
sudo chgrp ops-team /opt/lab-configs/network-diagnostic.conf
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Never Run `chmod -R 777` on System or Application Directories**
>
> `chmod -R 777` makes every file world-writable and executable. It creates severe security exposure and breaks services like `sshd` and `sudo`, which refuse to trust world-writable key files or config paths.

> [!CAUTION]
> **Recursive Ownership/Permission Changes Near `/` (`chown -R`, `chmod -R`)**
>
> A typo such as `sudo chown -R labadmin:labadmin / etc` (space after `/`) or running `chmod -R` inside `/etc` or `/usr` can break `sudo`, SSH, and package permissions across the entire server. Always double-check the exact target path and use `pwd` before running recursive commands.
