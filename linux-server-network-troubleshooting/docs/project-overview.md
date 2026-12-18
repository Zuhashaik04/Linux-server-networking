# Project Overview

## Title
**Linux Server Administration and Network Connectivity Troubleshooting**

## Purpose

This portfolio project provides a practical, beginner-friendly toolkit and structured lab curriculum for administering **Ubuntu 22.04 / 24.04 LTS** servers and diagnosing real-world network and service failures. It combines hands-on Linux administration guides, TCP/IP and packet-analysis labs, simulated incident postmortems, and read-only Bash diagnostic automation.

## Core Scope

- **Operating System**: Ubuntu 22.04 LTS and Ubuntu 24.04 LTS
- **Automation**: Portable Bash (`#!/usr/bin/env bash`) diagnostic and monitoring scripts
- **Networking Stack**: `iproute2` (`ip`, `ss`), TCP/IP, DNS (`dig`, `nslookup`, `resolvectl`), `traceroute`/`tracepath`, `curl`, `nc`, `lsof`
- **Remote Access & Firewall**: OpenSSH (`openssh-server`, key-based auth, `ssh.socket` awareness) and UFW (`ufw`)
- **Packet Analysis**: Wireshark, `tshark`, and `tcpdump`
- **Version Control**: Git and GitHub workflow hygiene (`.gitignore`, `.gitattributes`, LF line endings)

## Project Components

1. **Administration Guides (`linux-administration/`)**: Step-by-step exercises for user accounts, file permissions, `systemd` services, process signals, APT package management, and `journalctl`/system logs—each highlighting risky commands.
2. **Networking Labs (`networking/`)**: Practical walkthroughs covering IP addressing/CIDR, layer-by-layer TCP/IP checks, `systemd-resolved` DNS, sockets/ports, routing, SSH hardening, UFW rule safety, and packet capture filters.
3. **Diagnostic Scripts (`scripts/`)**: Nine non-destructive, configurable Bash utilities sharing a unified configuration file (`configurations/network/network-diagnostic.conf`) and consistent exit codes (`0`, `1`, `2`, `3`).
4. **Incident Scenarios (`troubleshooting/`)**: Seven simulated troubleshooting reports following an industry-standard incident structure (symptoms, diagnostic commands, root cause, resolution, verification, prevention, and safe lab reproduction).
5. **Architecture & Workflow Diagrams (`diagrams/`)**: Mermaid diagrams illustrating the two-server lab topology and step-by-step troubleshooting methodology.
