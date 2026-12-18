# Linux User and Group Management

Managing users and groups properly is the foundation of Linux server security and least-privilege administration on Ubuntu 22.04 and 24.04 LTS.

## Key Concepts

- **Users (`/etc/passwd`, `/etc/shadow`)**: Every process and login session runs under a UID (User ID). `root` is UID `0`; regular human accounts on Ubuntu start at UID `1000`.
- **Groups (`/etc/group`)**: Users belong to a primary group and zero or more supplementary groups (for example, `sudo` grants administrative privileges).
- **`adduser` vs `useradd`**: On Ubuntu, `adduser` is an interactive, beginner-friendly wrapper that creates the home directory and sets a password automatically. `useradd` is a lower-level binary suited for scripts.

## Practical Commands and Examples

### 1. Inspecting Users and Groups

```bash
# Show current user UID, GID, and group memberships
id

# Inspect a specific user
id labadmin

# Query user and group databases via NSS (works for local and directory accounts)
getent passwd labadmin
getent group sudo
```

**Expected Output (Example):**

```text
uid=1000(labadmin) gid=1000(labadmin) groups=1000(labadmin),27(sudo)
```

### 2. Creating a New User and Granting Sudo Access

```bash
# Create an interactive user with home directory /home/netops
sudo adduser netops

# Grant sudo privileges by appending (-a) to supplementary groups (-G)
sudo usermod -aG sudo netops

# Verify membership
id netops
```

### 3. Modifying Existing Users and Groups

```bash
# Create a custom group for lab operators
sudo groupadd ops-team

# Add an existing user to ops-team (ALWAYS include -a with -G)
sudo usermod -aG ops-team netops

# Lock or unlock a user password without deleting the account
sudo passwd -l netops
sudo passwd -u netops

# Inspect password aging status
sudo chage -l netops
```

### 4. Safely Deleting a User

Before removing an account, verify whether the user owns running processes, cron jobs, or important files in `/home/<user>`.

```bash
# Check for active processes owned by the user
pgrep -u netops -a

# Archive the home directory before deleting (recommended)
sudo tar -czf /root/netops-home-backup.tar.gz /home/netops

# Delete the user account while keeping /home/netops intact
sudo deluser netops

# Remove a user from a supplementary group without deleting the user
sudo gpasswd -d netops ops-team
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Home Directory Deletion (`deluser --remove-home` / `userdel -r`)**
>
> Running `sudo deluser --remove-home <user>` or `sudo userdel -r <user>` **permanently deletes the user's home directory and mail spool**. Always back up `/home/<user>` or omit `--remove-home` until you confirm no scripts, SSH keys, or data are needed.

> [!CAUTION]
> **Forgetting `-a` in `usermod -aG`**
>
> Running `sudo usermod -G ops-team labadmin` (without `-a`) **replaces all supplementary groups** and silently removes `labadmin` from `sudo`. Always use `usermod -aG`.

> [!WARNING]
> **Direct Edits to `/etc/passwd`, `/etc/group`, or `/etc/sudoers`**
>
> Never edit `/etc/sudoers` directly with a standard editor; syntax errors lock out `sudo`. Always use `sudo visudo` (or drop-in files checked with `sudo visudo -c -f /etc/sudoers.d/<file>`).
