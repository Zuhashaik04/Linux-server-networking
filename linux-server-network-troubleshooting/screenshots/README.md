# Screenshots Directory

This folder is reserved for real screenshots captured from your own Ubuntu 22.04 / 24.04 LTS lab environment. No fabricated screenshots are included in this repository.

## Suggested Screenshots to Capture

When documenting your lab work or portfolio submission, capture clean screenshots (with any sensitive IPs or account IDs redacted) using the suggested filenames below:

| Suggested Filename | What to Capture |
| --- | --- |
| `01-lab-vm-network-setup.png` | `ip addr` and `ip route` output on both lab machines |
| `02-system-health-check.png` | Running `./scripts/system_health_check.sh` in the terminal |
| `03-dns-diagnostics.png` | `dig example.com` and `./scripts/dns_diagnostic.sh` output |
| `04-ssh-key-login.png` | Successful SSH key-based login between Server 1 and Server 2 |
| `05-ufw-firewall-status.png` | `sudo ufw status numbered` showing SSH and web rules |
| `06-wireshark-tcp-handshake.png` | Wireshark showing a TCP three-way handshake (`SYN`, `SYN-ACK`, `ACK`) |
| `07-diagnostic-report-preview.png` | Snippet of a generated report from `reports/` |
