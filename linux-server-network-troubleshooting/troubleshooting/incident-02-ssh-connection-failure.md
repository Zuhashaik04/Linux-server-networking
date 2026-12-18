> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 02: SSH Key Authentication Failure Between Lab Servers

## 2. Problem Description

After copying an SSH key to `server2` (`192.168.56.20`), `labadmin` on `server1` (`192.168.56.10`) is rejected during key-based SSH login and falls back to password prompt or `Permission denied (publickey)`.

## 3. Symptoms

- `ssh -i ~/.ssh/id_ed25519 labadmin@192.168.56.20` fails with `Permission denied (publickey)` (or prompts for a password despite a key being offered).
- Ping and TCP port `22` reachability (`nc -zv 192.168.56.20 22`) succeed.

## 4. Initial Investigation

1. Confirm TCP port `22` is open so network/firewall drops are ruled out.
2. Run `ssh -vvv` from the client to observe whether the client offers the key and whether the server rejects it.
3. Inspect `/var/log/auth.log` or `journalctl -u ssh` on `server2` via local console or secondary session.

## 5. Commands Used

```bash
# Client side (server1): test port 22 and run verbose SSH client debug
nc -zv -w 3 192.168.56.20 22
ssh -vvv -o PasswordAuthentication=no -i ~/.ssh/id_ed25519 labadmin@192.168.56.20

# Server side (server2, via console or open backup session): inspect permissions and logs
ls -ld ~/.ssh ~/.ssh/authorized_keys
sudo grep -i "Authentication refused\|sshd" /var/log/auth.log | tail -n 20
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ ls -ld ~/.ssh ~/.ssh/authorized_keys
drwxrwxrwx 2 labadmin labadmin 4096 Mar 15 11:02 /home/labadmin/.ssh
-rw-rw-rw- 1 labadmin labadmin   98 Mar 15 11:02 /home/labadmin/.ssh/authorized_keys
```

```text
$ sudo tail -n 5 /var/log/auth.log
sshd[2145]: Authentication refused: bad ownership or modes for file /home/labadmin/.ssh/authorized_keys
```

## 7. Root Cause

`sshd` runs with `StrictModes yes` by default and refuses public key authentication because `/home/labadmin/.ssh` and `/home/labadmin/.ssh/authorized_keys` had overly permissive group/world write permissions (`777`/`666`).

## 8. Resolution

On `server2`, restore strict ownership and permissions:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
chown -R labadmin:labadmin ~/.ssh
```

## 9. Verification

From `server1`, confirm key-based login succeeds in a new terminal session:

```bash
ssh -o PasswordAuthentication=no -i ~/.ssh/id_ed25519 labadmin@192.168.56.20 "hostname && whoami"
```

## 10. Preventive Measures

- Always use `ssh-copy-id` instead of manual copy/paste when deploying keys.
- Never run `chmod -R 777` in home directories.
- Never disable `PasswordAuthentication` in `/etc/ssh/sshd_config.d/` until key login is verified in a separate session.

---

### Safe Lab Reproduction & Revert

> [!WARNING]
> Keep an active console or password-enabled session open on `server2` before reproducing.

- **Reproduce safely (on `server2`):**
  ```bash
  chmod 777 ~/.ssh/authorized_keys
  ```
- **Revert (on `server2`):**
  ```bash
  chmod 700 ~/.ssh
  chmod 600 ~/.ssh/authorized_keys
  ```
