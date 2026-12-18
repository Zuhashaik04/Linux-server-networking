# Linux Server Administration and Network Connectivity Troubleshooting

A practical, beginner-friendly portfolio repository for **Ubuntu 22.04 / 24.04 LTS** system administration, TCP/IP network diagnostics, firewall and SSH hardening, packet analysis, and incident documentation—supported by configurable, non-destructive Bash automation scripts.

## Table of Contents

- [Project Description](#project-description)
- [Problem Statement](#problem-statement)
- [Objectives](#objectives)
- [Technologies Used](#technologies-used)
- [Key Features](#key-features)
- [Architecture & Troubleshooting Workflow](#architecture--troubleshooting-workflow)
- [Folder Structure](#folder-structure)
- [Installation](#installation)
- [Environment Setup](#environment-setup)
- [How to Run the Scripts](#how-to-run-the-scripts)
- [Linux Administration Exercises](#linux-administration-exercises)
- [Networking Exercises](#networking-exercises)
- [Troubleshooting Scenarios](#troubleshooting-scenarios)
- [Screenshots](#screenshots)
- [Security Considerations](#security-considerations)
- [Learning Outcomes](#learning-outcomes)
- [License](#license)

---

## Project Description

This repository organizes end-to-end Ubuntu server operations into an actionable learning lab and diagnostic toolkit. Instead of memorizing isolated commands, learners configure a two-server Ubuntu lab, apply safe SSH and UFW baselines, analyze network packets, walk through seven simulated outage postmortems, and run modular Bash health and connectivity checks.

For full context, see [Project Overview](docs/project-overview.md).

## Problem Statement

Beginner administrators and support engineers often struggle to connect system-level symptoms (`Service failed`, `Connection timed out`, `Could not resolve host`, `Permission denied`) to their underlying root causes across Linux permissions, `systemd`, DNS, routing, firewalls, and transport sockets. Without a structured workflow and safe diagnostic tooling, ad-hoc fixes can cause SSH lockouts or unintended service downtime.

## Objectives

1. Build and configure a reproducible two-machine Ubuntu 22.04 / 24.04 LTS lab (VirtualBox or AWS EC2).
2. Master foundational Linux administration: users, permissions, processes, `systemd` services, APT packages, and logs.
3. Diagnose network failures layer by layer using `iproute2`, `dig`, `nslookup`, `traceroute`, `ss`, `lsof`, `nc`, `curl`, and Wireshark/`tshark`/`tcpdump`.
4. Harden remote access (`openssh-server`) and host firewalls (`ufw`) using validation-first workflows.
5. Automate read-only health checks and timestamped diagnostic reporting with portable Bash scripts.
6. Document faults using structured incident reports with root-cause analysis and preventive controls.

## Technologies Used

- **Operating System**: Ubuntu 22.04 LTS / Ubuntu 24.04 LTS
- **Shell & Automation**: Bash (`#!/usr/bin/env bash`), `set -uo pipefail`
- **Core Networking**: `iproute2` (`ip`, `ss`), `iputils-ping`, `traceroute`, `tracepath`, `curl`, `wget`, `netcat-openbsd` (`nc`), `lsof`
- **DNS**: `dnsutils` (`dig`, `nslookup`), `systemd-resolved` (`resolvectl`)
- **Remote Access & Firewall**: OpenSSH (`openssh-server`), Uncomplicated Firewall (`ufw`)
- **Packet Analysis**: Wireshark, `tshark`, `tcpdump`
- **Diagrams & Version Control**: Mermaid, Git, GitHub

## Key Features

- **9 Read-Only Diagnostic Scripts** sharing centralized defaults in [network-diagnostic.conf](configurations/network/network-diagnostic.conf), CLI overrides, `--help`, dependency checks, `NO_COLOR`/non-TTY support, and unified exit codes (`0` OK, `1` warning/check failed, `2` usage error, `3` missing dependency).
- **Safety-First Config Templates**:
  - [sshd_config.example](configurations/ssh/sshd_config.example) keeps `PasswordAuthentication yes` until key login is verified in a separate session and documents Ubuntu 24.04 `ssh.socket` behavior.
  - [ufw-rules.sh](configurations/firewall/ufw-rules.sh) runs in dry-run mode by default, requires `--apply`, and refuses to enable UFW without an SSH allow rule.
- **14 Guided Administration & Networking Labs** with expected outputs and clearly marked risky commands.
- **7 Simulated Incident Reports** with safe lab reproduction and revert steps.

## Architecture & Troubleshooting Workflow

### Lab Network Architecture

Source: [diagrams/network-architecture.mmd](diagrams/network-architecture.mmd)

```mermaid
flowchart LR
    Client["Client Machine"] --> Network["Lab Network (NAT / Host-Only / VPC)"]
    Network --> Server1["Linux Server 1"]

    subgraph Server1Services["Linux Server 1 Roles"]
        direction TB
        S1_SSH["SSH Service"]
        S1_DNS["DNS Configuration"]
        S1_UFW["Firewall (UFW)"]
        S1_SVC["System Services"]
        S1_SCR["Diagnostic Scripts"]
    end

    Server1 --> Server1Services
    Server1 --> Server2["Linux Server 2"]

    subgraph Server2Services["Linux Server 2 Roles"]
        direction TB
        S2_NET["Network Services"]
        S2_TEST["Connectivity Testing"]
        S2_LOG["Log Analysis"]
    end

    Server2 --> Server2Services
```

### Troubleshooting Workflow

Source: [diagrams/troubleshooting-workflow.mmd](diagrams/troubleshooting-workflow.mmd)

```mermaid
flowchart TD
    A["Problem Reported"] --> B["Initial Diagnosis"]
    B --> C["Check Network Connectivity"]
    C --> D["Check DNS"]
    D --> E["Check Routing"]
    E --> F["Check Firewall"]
    F --> G["Check Services"]
    G --> H["Identify Root Cause"]
    H --> I["Apply Resolution"]
    I --> J["Verify Connectivity"]
    J --> K["Document Incident"]
```

## Folder Structure

```text
linux-server-network-troubleshooting/
├── .gitattributes
├── .gitignore
├── LICENSE
├── README.md
├── requirements.txt
├── configurations/
│   ├── firewall/
│   │   └── ufw-rules.sh
│   ├── network/
│   │   └── network-diagnostic.conf
│   └── ssh/
│       └── sshd_config.example
├── diagrams/
│   ├── network-architecture.mmd
│   └── troubleshooting-workflow.mmd
├── docs/
│   ├── command-reference.md
│   ├── environment-setup.md
│   ├── installation-guide.md
│   ├── project-overview.md
│   ├── security-best-practices.md
│   ├── testing-guide.md
│   └── troubleshooting-guide.md
├── linux-administration/
│   ├── file-permissions.md
│   ├── log-management.md
│   ├── package-management.md
│   ├── process-management.md
│   ├── service-management.md
│   └── user-management.md
├── networking/
│   ├── dns-configuration.md
│   ├── firewall-configuration.md
│   ├── ip-addressing.md
│   ├── packet-analysis.md
│   ├── port-management.md
│   ├── routing.md
│   ├── ssh-configuration.md
│   └── tcp-ip-basics.md
├── reports/
│   └── README.md
├── screenshots/
│   └── README.md
├── scripts/
│   ├── disk_monitor.sh
│   ├── dns_diagnostic.sh
│   ├── firewall_status.sh
│   ├── generate_diagnostic_report.sh
│   ├── memory_monitor.sh
│   ├── network_connectivity_check.sh
│   ├── port_scanner.sh
│   ├── service_monitor.sh
│   └── system_health_check.sh
└── troubleshooting/
    ├── incident-01-dns-resolution-failure.md
    ├── incident-02-ssh-connection-failure.md
    ├── incident-03-network-connectivity-failure.md
    ├── incident-04-firewall-blocking-traffic.md
    ├── incident-05-web-server-unreachable.md
    ├── incident-06-high-disk-usage.md
    └── incident-07-service-failure.md
```

## Installation

Install the Ubuntu APT dependencies documented in [requirements.txt](requirements.txt) and make the scripts executable:

```bash
git clone https://github.com/<your-username>/linux-server-network-troubleshooting.git
cd linux-server-network-troubleshooting

sudo apt update
sudo apt install -y openssh-server ufw dnsutils traceroute netcat-openbsd lsof curl tshark tcpdump

chmod +x scripts/*.sh
chmod +x configurations/firewall/ufw-rules.sh
```

See [Installation Guide](docs/installation-guide.md) for optional packages (`wireshark`, `net-tools`) and verification steps.

## Environment Setup

Follow [Environment Setup Guide](docs/environment-setup.md) to configure two Ubuntu 22.04 / 24.04 LTS machines (`server1` and `server2`) using either **VirtualBox** (NAT + Host-Only/Internal network) or **AWS EC2** (Security Group rules and VPC private IPs), including `hostnamectl`, Netplan with `sudo netplan try`, user accounts, and SSH key authentication.

## How to Run the Scripts

All scripts share a consistent exit-code convention:

| Exit Code | Meaning |
| --- | --- |
| `0` | All checks passed / OK |
| `1` | Warning threshold exceeded or check failed |
| `2` | Invalid CLI usage or missing required flag |
| `3` | Missing system dependency |

Run any script with `--help` for full options, or inspect [Testing Guide](docs/testing-guide.md) and [Command Reference](docs/command-reference.md):

```bash
# System health summary (OS, kernel, CPU load, memory, disk)
./scripts/system_health_check.sh

# ICMP ping, TCP port, and HTTP/HTTPS checks
./scripts/network_connectivity_check.sh --ping "127.0.0.1 192.168.56.20" --tcp "192.168.56.20:22"

# DNS resolver inspection and domain resolution tests
./scripts/dns_diagnostic.sh --domains "example.com example.org"

# Authorized, rate-limited TCP port check (localhost/RFC1918 or allowlist only)
./scripts/port_scanner.sh --i-am-authorized --host 127.0.0.1 --ports 22,80,443

# Disk and memory threshold monitors
./scripts/disk_monitor.sh --threshold 80
./scripts/memory_monitor.sh --threshold 85

# Check systemd services (defaults: ssh ufw)
./scripts/service_monitor.sh --services "ssh ufw"

# Inspect UFW firewall status and numbered rules (sudo required for rules)
sudo ./scripts/firewall_status.sh

# Generate a full timestamped diagnostic report in reports/
./scripts/generate_diagnostic_report.sh
```

## Linux Administration Exercises

- [User and Group Management](linux-administration/user-management.md)
- [File Permissions and Ownership](linux-administration/file-permissions.md)
- [Service Management (`systemd`)](linux-administration/service-management.md)
- [Process Management and Signals](linux-administration/process-management.md)
- [Package Management (`apt`)](linux-administration/package-management.md)
- [Log Management (`journalctl`, `syslog`, `auth.log`, `dmesg`)](linux-administration/log-management.md)

## Networking Exercises

- [IP Addressing and Interfaces](networking/ip-addressing.md)
- [TCP/IP Basics and Layer-by-Layer Diagnostics](networking/tcp-ip-basics.md)
- [DNS Configuration and `systemd-resolved`](networking/dns-configuration.md)
- [Port Management and Sockets (`ss`, `lsof`, `nc`)](networking/port-management.md)
- [Routing and Default Gateways](networking/routing.md)
- [SSH Configuration and Key Authentication](networking/ssh-configuration.md)
- [UFW Firewall Configuration](networking/firewall-configuration.md)
- [Packet Analysis (Wireshark, `tshark`, `tcpdump`)](networking/packet-analysis.md)

## Troubleshooting Scenarios

Follow the methodology in [Structured Troubleshooting Guide](docs/troubleshooting-guide.md) across seven **simulated** incident reports (outputs are illustrative examples, not captured from a live production system):

- [Incident 01: DNS Resolution Failure](troubleshooting/incident-01-dns-resolution-failure.md)
- [Incident 02: SSH Connection Failure](troubleshooting/incident-02-ssh-connection-failure.md)
- [Incident 03: Network Connectivity Failure](troubleshooting/incident-03-network-connectivity-failure.md)
- [Incident 04: Firewall Blocking Traffic](troubleshooting/incident-04-firewall-blocking-traffic.md)
- [Incident 05: Web Server Unreachable](troubleshooting/incident-05-web-server-unreachable.md)
- [Incident 06: High Disk Utilization](troubleshooting/incident-06-high-disk-usage.md)
- [Incident 07: Linux Service Failure](troubleshooting/incident-07-service-failure.md)

## Screenshots

No fabricated screenshots are included. Real screenshots are intended to be captured from your own Ubuntu 22.04 / 24.04 LTS lab environment and saved into `screenshots/` (with any sensitive IPs or account details redacted). See [screenshots/README.md](screenshots/README.md) for the recommended capture list and filenames.

## Security Considerations

- Never commit `.env`, private SSH keys (`id_rsa*`, `id_ed25519*`), `.pem`/`.key` files, packet captures (`.pcap*`), or generated reports (`reports/*` is git-ignored except `reports/README.md`).
- Only run `port_scanner.sh` and packet captures on systems and lab networks you own or have explicit permission to test.
- Always validate SSH configs (`sudo sshd -t`) and keep a second SSH session open before reloading `ssh`.
- Always allow SSH (`22/tcp`) before enabling UFW, and test Netplan changes with `sudo netplan try`.

Read the full guidelines in [Security Best Practices](docs/security-best-practices.md).

## Learning Outcomes

By completing the exercises, scripts, and incident labs in this repository, you will be able to:

- Provision and network two Ubuntu LTS servers cleanly with Netplan and key-based SSH.
- Diagnose and isolate network faults systematically across link, IP, routing, firewall, DNS, socket, and service layers.
- Interpret packet captures (`SYN`, `SYN-ACK`, `RST`, retransmissions, DNS response codes) in Wireshark, `tshark`, and `tcpdump`.
- Write safe, portable, configurable Bash diagnostic utilities with proper argument validation and exit codes.
- Produce clear, reproducible incident postmortems without exposing sensitive host data.

## License

This project is licensed under the MIT License—see [LICENSE](LICENSE).
