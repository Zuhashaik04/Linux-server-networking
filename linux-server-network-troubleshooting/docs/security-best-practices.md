# Security Best Practices

Every script, configuration template, and lab procedure in this repository is designed to prevent accidental lockouts, unauthorized scanning, and credential leaks.

## 1. SSH Safety Rules

- **Back up before editing**: `sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak`
- **Use drop-in files**: Place custom settings under `/etc/ssh/sshd_config.d/99-lab-hardening.conf` instead of modifying the main package config directly.
- **Keep `PasswordAuthentication yes` until key login is verified**: Never disable password authentication before testing key-based login in a **separate terminal session**.
- **Validate before reloading**: Always run `sudo sshd -t` first, keep an existing SSH session open, and use `sudo systemctl reload ssh` (not `restart`) only after validation passes.
- **Ubuntu 24.04 `ssh.socket` note**: Port changes require updating `ssh.socket` (`sudo systemctl edit ssh.socket`) in addition to `sshd_config.d/`.

## 2. Firewall (UFW) Safety Rules

- **Allow SSH BEFORE enabling UFW**: Always configure `sudo ufw allow 22/tcp` (or your custom SSH port) before running `sudo ufw enable`.
- **Dry-run first**: Use `./configurations/firewall/ufw-rules.sh` without `--apply` to inspect the exact rules before applying them.
- **Avoid `ufw --force reset`**: Delete individual rules with `sudo ufw status numbered` and `sudo ufw delete <number>` instead of resetting the entire firewall.

## 3. Authorized Testing & Packet Capture Only

- Run `port_scanner.sh` **only** against `localhost`, RFC1918 lab ranges you control, or targets explicitly listed in your own `--allowlist` file with `--i-am-authorized`.
- Never run packet captures (`wireshark`, `tshark`, `tcpdump`) on networks or systems you do not own or have written authorization to inspect.

## 4. Secrets, Keys, and Diagnostic Reports

- **Never commit secrets**: `.gitignore` blocks `.env`, `*.pem`, `*.key`, `id_rsa*`, `id_ed25519*`, `*.pcap*`, `*.log`, and `reports/*` (except `reports/README.md`).
- **Redact before sharing**: Diagnostic reports in `reports/` and screenshots in `screenshots/` can expose internal IPs, hostnames, usernames, and open ports. Review and redact sensitive fields before publishing or submitting.
- **Documentation IP ranges**: All documentation examples use RFC1918 private addresses (`192.168.56.0/24`, `10.0.0.0/8`) or RFC 5737 documentation blocks (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`).
