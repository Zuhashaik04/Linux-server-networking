# UFW Firewall Configuration and Safety Practices

Uncomplicated Firewall (`ufw`) is Ubuntu's host firewall frontend for `iptables`/`nftables`. It controls inbound and outbound traffic on the server.

## Core Concepts

- **Default Policies**:
  - `default deny incoming`: Drops unsolicited inbound traffic unless explicitly allowed.
  - `default allow outgoing`: Permits the server to initiate outbound connections (APT updates, DNS queries, HTTP requests).
- **Order of Operations on Remote Machines**:
  **ALWAYS allow SSH (`22/tcp` or your custom SSH port) BEFORE running `sudo ufw enable`.** Enabling UFW with `default deny incoming` and no SSH rule immediately locks out new SSH sessions.

## Practical Commands and Examples

### 1. Inspect Status and Policies

```bash
# Summary view
sudo ufw status

# Detailed status with default policies and logging level
sudo ufw status verbose

# Numbered rule list (used when deleting specific rules by index)
sudo ufw status numbered
```

### 2. Configure Baseline Rules Safely

```bash
# 1. Set safe default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# 2. ALWAYS allow SSH first!
sudo ufw allow 22/tcp comment 'Allow SSH'

# 3. Allow web traffic (if hosting Nginx/Apache)
sudo ufw allow 80/tcp comment 'Allow HTTP'
sudo ufw allow 443/tcp comment 'Allow HTTPS'

# 4. Example: Explicitly deny an insecure port (e.g., Telnet 23/tcp)
sudo ufw deny 23/tcp comment 'Block Telnet'

# 5. Enable UFW only after confirming SSH is allowed
sudo ufw enable
```

### 3. Deleting Rules and Disabling UFW

```bash
# Delete a rule by its exact specification
sudo ufw delete allow 80/tcp

# Or inspect rule numbers and delete by rule index
sudo ufw status numbered
sudo ufw delete 2

# Temporarily disable UFW during lab isolation testing
sudo ufw disable
```

### 4. Using the Project's Safe Firewall Script

This repository includes [ufw-rules.sh](../configurations/firewall/ufw-rules.sh), which:
- Runs in **dry-run mode by default** (prints commands without changing anything)
- Requires an explicit `--apply` flag to execute
- Refuses to enable UFW unless an SSH allow rule is included
- Never uses `ufw --force reset`

```bash
# Preview baseline rules (dry-run, safe without sudo)
./configurations/firewall/ufw-rules.sh --allow-web

# Apply baseline rules after reviewing dry-run output
sudo ./configurations/firewall/ufw-rules.sh --allow-web --apply
```

## Risky Commands (Read Before Running)

> [!CAUTION]
> **Never Run `sudo ufw enable` Before Allowing SSH**
>
> On a remote VM or EC2 instance, enabling UFW without an SSH allow rule blocks remote access. Keep an active terminal open and test a new SSH connection immediately after enabling.

> [!CAUTION]
> **Avoid `sudo ufw --force reset` on Production Hosts**
>
> `ufw --force reset` disables UFW and wipes all custom rules without confirmation, leaving services exposed or breaking carefully ordered rules. Delete individual rules with `sudo ufw delete` instead.
