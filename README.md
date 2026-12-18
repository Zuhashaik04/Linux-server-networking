1. Project Overview

The Linux Server Administration and Network Troubleshooting project is a practical, hands-on project designed to demonstrate Linux system administration, network configuration, server monitoring, and troubleshooting techniques using Ubuntu Linux.

The project focuses on identifying and resolving common server and network-related issues such as DNS resolution failures, SSH connection problems, network connectivity issues, firewall restrictions, high disk usage, and service failures.

It includes Bash automation scripts for system health monitoring, network diagnostics, DNS checks, port scanning, firewall inspection, and diagnostic report generation.

The project also provides practical administration exercises, network configuration guides, security best practices, and seven simulated troubleshooting scenarios to understand real-world server management.

2. Key Features

- Linux System Administration: Manage users, groups, file permissions, processes, packages, services, and system logs.
- Network Connectivity Testing: Diagnose network issues using ping, TCP connectivity checks, HTTP/HTTPS checks, and routing diagnostics.
- DNS Troubleshooting: Identify DNS resolution failures and inspect DNS configurations using dig and nslookup.
- SSH Configuration: Configure secure remote server access using OpenSSH and SSH key authentication.
- Firewall Management: Configure and inspect firewall rules using UFW (Uncomplicated Firewall).
- Port Monitoring: Identify open and accessible TCP ports through authorized port-scanning scripts.
- System Health Monitoring: Monitor CPU load, memory usage, disk utilization, and system status.
- Bash Automation: Automate repetitive administration and network diagnostic tasks using nine modular Bash scripts.
- Diagnostic Report Generation: Generate timestamped reports containing system health and network diagnostic information.
- Real-World Troubleshooting Scenarios: Work through seven simulated incidents involving DNS, SSH, connectivity, firewall, web server, disk usage, and service failures.
- Documentation: Includes command references, administration exercises, network configuration guides, architecture diagrams, and security recommendations.

3. Technologies Used

Category| Technologies
Operating System| Ubuntu 22.04 / 24.04 LTS
Scripting| Bash Shell Scripting
Networking| TCP/IP, IP Addressing, Routing
Network Diagnostics| Ping, Traceroute, Netcat, Curl
DNS Management| Dig, Nslookup, systemd-resolved
Remote Access| OpenSSH, SSH
Firewall| UFW
Packet Analysis| Wireshark, Tshark, Tcpdump
System Monitoring| Linux System Commands, Systemd, Journalctl
Network Utilities| iproute2, ss, lsof
Virtualization| Oracle VirtualBox
Cloud Environment| AWS EC2
Version Control| Git and GitHub
Documentation| Markdown, Mermaid Diagrams

4. Installation and Setup

Prerequisites

Before running the project, ensure you have:

- Ubuntu 22.04 LTS or Ubuntu 24.04 LTS.
- A user account with sudo privileges.
- Git installed.
- Internet connectivity for installing required packages.
- Two Ubuntu virtual machines or cloud instances for the complete networking lab.

Step 1: Clone the Repository

Open the Ubuntu terminal and execute:

git clone https://github.com/<Zuhashaik04>/linux-server-network-troubleshooting.git

Navigate to the project directory:

cd linux-server-network-troubleshooting

Step 2: Update the Package Manager

Update the Ubuntu package lists:

sudo apt update

Step 3: Install Required Dependencies

Install the required Linux networking and administration tools:

sudo apt install -y openssh-server ufw dnsutils traceroute netcat-openbsd lsof curl tshark tcpdump

Optional tools:

sudo apt install -y wireshark net-tools

Step 4: Set Script Permissions

Make the Bash scripts executable:

chmod +x scripts/*.sh

Also make the firewall configuration script executable:

chmod +x configurations/firewall/ufw-rules.sh

Step 5: Configure Network Settings

Open the shared network diagnostic configuration file:

nano configurations/network/network-diagnostic.conf

Update the target IP addresses according to your lab environment.

Save the configuration after making the necessary changes.

Step 6: Verify the Installation

Check whether the diagnostic scripts are working:

./scripts/system_health_check.sh --help

Run the system health check:

./scripts/system_health_check.sh

If the installation is successful, the script will display system information and health diagnostics.

5. Running the Project

Execute the following commands to test different project functionalities:

System Health Check

./scripts/system_health_check.sh

Network Connectivity Check

./scripts/network_connectivity_check.sh

DNS Diagnostics

./scripts/dns_diagnostic.sh

Firewall Status

sudo ./scripts/firewall_status.sh

Disk Usage Monitoring

./scripts/disk_monitor.sh --threshold 80

Memory Monitoring

./scripts/memory_monitor.sh --threshold 85

Service Monitoring

./scripts/service_monitor.sh --services "ssh ufw"

Diagnostic Report Generation

./scripts/generate_diagnostic_report.sh

For detailed command options, execute any script with the "--help" argument.

6. Project Structure

The repository is organized into the following modules:

- "configurations/" – SSH, firewall, and network diagnostic configurations.
- "diagrams/" – Network architecture and troubleshooting workflow diagrams.
- "docs/" – Installation, setup, testing, and troubleshooting documentation.
- "linux-administration/" – Linux user management, permissions, processes, services, and logs.
- "networking/" – TCP/IP, DNS, routing, SSH, firewall, and packet analysis.
- "scripts/" – Nine automated Bash diagnostic and monitoring scripts.
- "troubleshooting/" – Seven simulated real-world incident reports.
- "reports/" – Generated diagnostic report location.
- "screenshots/" – Project screenshot documentation.

7. Learning Outcomes

- Understanding Linux server administration and system management.
- Configuring and troubleshooting TCP/IP networks.
- Managing DNS, SSH, firewall rules, and network ports.
- Automating system monitoring and diagnostic tasks using Bash.
- Identifying server performance and connectivity issues.
- Applying basic server security and troubleshooting practices.
- Developing practical Linux administration and network troubleshooting skills.

8. Project Objective

The primary objective of this project is to develop practical skills in Linux server management, network troubleshooting, and Bash automation by simulating real-world IT infrastructure support and administration scenarios.
