# Lab Environment Setup Guide

This guide sets up a safe two-machine Ubuntu 22.04 / 24.04 LTS lab (`server1` and `server2`) so you can practice SSH, DNS, routing, UFW, service diagnostics, and packet captures without risking production systems.

Choose **Option A (Local VirtualBox VMs)** or **Option B (Two AWS EC2 Instances)**.

---

## Option A: Two VirtualBox VMs (Recommended for Local Labs)

Create two Ubuntu 22.04 / 24.04 LTS Server VMs (`server1` and `server2`). For **each VM**, configure two virtual network adapters in VirtualBox Settings -> Network:

1. **Adapter 1 — NAT**: Provides outbound internet access for `sudo apt update` and package installs.
2. **Adapter 2 — Host-Only Adapter** (or **Internal Network**): Provides a private, isolated VM-to-VM and host-to-VM network (example subnet: `192.168.56.0/24`).
   - `server1` Host-Only IP: `192.168.56.10/24`
   - `server2` Host-Only IP: `192.168.56.20/24`

---

## Option B: Two AWS EC2 Instances (Cloud Lab)

Launch two Ubuntu 22.04 / 24.04 LTS instances in the same VPC subnet (example private IPs: `10.0.1.10` and `10.0.1.20`):

- **Security Group Rules**:
  - Inbound SSH (`TCP 22`): Source restricted to **My IP** (your workstation public IP/32) and the lab VPC subnet (`10.0.1.0/24`).
  - Inbound Lab Traffic (`ICMP`, `TCP 80`, `TCP 443`, `TCP 8080`): Source restricted to the **Security Group itself** (or `10.0.1.0/24`)—never `0.0.0.0/0` for internal test ports.
- **Note**: On EC2, do **not** overwrite the primary DHCP interface with a static Netplan IP unless required; use the AWS-assigned private IPs (`ip -br addr`) for VM-to-VM testing.

---

## Step 1: Set Hostnames and Local Name Mapping

Run on **server1**:

```bash
sudo hostnamectl set-hostname server1
hostnamectl status
```

Run on **server2**:

```bash
sudo hostnamectl set-hostname server2
hostnamectl status
```

Add both hosts to `/etc/hosts` on **both** machines (adjust IPs if using EC2 private IPs):

```bash
sudo tee -a /etc/hosts <<'EOF'
192.168.56.10 server1
192.168.56.20 server2
EOF
```

**Expected Output (`hostnamectl --static` Example on server1):**

```text
server1
```

---

## Step 2: Configure Static Host-Only IP via Netplan (VirtualBox)

First inspect interface names on each VM (`enp0s3` is usually NAT; `enp0s8` is usually Host-Only):

```bash
ip -br link
```

Create `/etc/netplan/01-lab-network.yaml` on **server1** (`192.168.56.10/24`):

```bash
sudo tee /etc/netplan/01-lab-network.yaml <<'EOF'
network:
  version: 2
  ethernets:
    enp0s8:
      dhcp4: false
      addresses:
        - 192.168.56.10/24
EOF
sudo chmod 600 /etc/netplan/01-lab-network.yaml
```

On **server2**, use the exact same structure with `192.168.56.20/24` instead of `192.168.56.10/24`. Notice there is no `gateway4` / default route on `enp0s8` so `enp0s3` (NAT) remains the default internet gateway.

### Apply Safely Using `netplan try`

> [!CAUTION]
> **Always use `sudo netplan try` instead of `sudo netplan apply` on remote machines.**
> `netplan try` validates the YAML and automatically rolls back after 120 seconds if you lose connectivity and fail to press `Enter`.

```bash
sudo netplan try
```

Verify the assigned IP and connectivity between VMs:

```bash
ip -br addr
ping -c 3 192.168.56.20
```

**Expected Output (Example on server1):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
enp0s8           UP             192.168.56.10/24
```

---

## Step 3: Create Lab User Accounts and Permissions

Create a dedicated non-root operator account (`labadmin`) on **both** machines:

```bash
sudo adduser labadmin
sudo usermod -aG sudo labadmin
id labadmin
```

**Expected Output (Example):**

```text
uid=1001(labadmin) gid=1001(labadmin) groups=1001(labadmin),27(sudo)
```

Verify script permissions inside the cloned project directory:

```bash
chmod +x scripts/*.sh
chmod +x configurations/firewall/ufw-rules.sh
```

---

## Step 4: Configure SSH Between `server1` and `server2`

Install and verify `openssh-server` on **both** machines:

```bash
sudo apt update
sudo apt install -y openssh-server
systemctl status ssh --no-pager
```

From **server1** (logged in as `labadmin`), generate an Ed25519 key pair and copy it to **server2**:

```bash
ssh-keygen -t ed25519 -C "labadmin@server1"
chmod 700 ~/.ssh
ssh-copy-id -i ~/.ssh/id_ed25519.pub labadmin@192.168.56.20
```

On **server2**, verify `.ssh` permissions are strict (`700` for directory, `600` for `authorized_keys`):

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
ls -ld ~/.ssh ~/.ssh/authorized_keys
```

Test passwordless key login from **server1** to **server2**:

```bash
ssh -i ~/.ssh/id_ed25519 labadmin@192.168.56.20 "hostname && ip -br addr"
```
