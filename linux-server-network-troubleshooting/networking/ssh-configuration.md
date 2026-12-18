# SSH Server Configuration, Key Authentication, and Safe Hardening

OpenSSH (`openssh-server`) provides encrypted remote administration. Because misconfiguring SSH can lock you out of a remote server, every change must follow a strict validation workflow.

## 1. Installing and Checking SSH

```bash
# Install OpenSSH server on Ubuntu 22.04 / 24.04 LTS
sudo apt update
sudo apt install -y openssh-server

# Verify SSH is running and enabled
systemctl status ssh
sudo ss -tulnp | grep ':22'
```

> [!NOTE]
> **Ubuntu 24.04 LTS Socket Activation (`ssh.socket`)**
>
> On Ubuntu 24.04 LTS, OpenSSH may use `systemd` socket activation (`ssh.socket`) rather than a continuously listening `ssh.service` daemon. If you change the SSH `Port` in `/etc/ssh/sshd_config.d/`, you must also override `ssh.socket` (`sudo systemctl edit ssh.socket`) and run `sudo systemctl daemon-reload && sudo systemctl restart ssh.socket` for the new port to take effect.

## 2. Setting Up SSH Key Authentication

Run these commands on the **client machine** (or Server 1 connecting to Server 2):

```bash
# Generate an Ed25519 key pair (choose a strong passphrase)
ssh-keygen -t ed25519 -C "labadmin@client-vm"

# Copy the public key safely to Server 2
ssh-copy-id -i ~/.ssh/id_ed25519.pub labadmin@192.168.56.20

# Connect using the key
ssh -i ~/.ssh/id_ed25519 labadmin@192.168.56.20
```

### Required `~/.ssh` File Permissions

`sshd` (`StrictModes yes`) rejects key authentication if permissions are too open:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
chmod 600 ~/.ssh/id_ed25519
chmod 644 ~/.ssh/id_ed25519.pub
```

## 3. Safe SSH Configuration Workflow

Reference template: [sshd_config.example](../configurations/ssh/sshd_config.example)

Follow these steps in order—never skip validation:

1. **Back up the main config first:**
   ```bash
   sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
   ```
2. **Use a drop-in file under `/etc/ssh/sshd_config.d/`:**
   ```bash
   sudo cp configurations/ssh/sshd_config.example /etc/ssh/sshd_config.d/99-lab-hardening.conf
   ```
3. **Keep `PasswordAuthentication yes` initially** (the default in `sshd_config.example`). **Never** disable password authentication until you have verified key-based login in a **separate terminal session**.
4. **Validate syntax before touching the running daemon:**
   ```bash
   sudo sshd -t
   ```
5. **Keep your existing SSH session open** as a safety lifeline, then **reload** (do not restart) only after `sudo sshd -t` exits `0`:
   ```bash
   sudo systemctl reload ssh
   ```
6. **Test in a brand-new terminal** while the first session stays open:
   ```bash
   ssh -v labadmin@192.168.56.20
   ```
7. Only after confirming key login succeeds in the separate session should you optionally set `PasswordAuthentication no`, re-run `sudo sshd -t`, and reload again.

## 4. Troubleshooting SSH Failures

```bash
# Client-side verbose debug output (shows key offers and rejection reasons)
ssh -vvv labadmin@192.168.56.20

# Server-side authentication logs
sudo tail -n 50 /var/log/auth.log
sudo journalctl -u ssh -n 50 --no-pager
```

Common causes:
- Wrong permissions on `~/.ssh` (`700`) or `~/.ssh/authorized_keys` (`600`)
- UFW or cloud security group blocking TCP port `22`
- `sshd` syntax error preventing reload/start (`sudo sshd -t` catches this)
- `AllowUsers` omitting the target username
