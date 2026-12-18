# Packet Analysis with Wireshark, tshark, and tcpdump

When logs and port checks are ambiguous, packet capture reveals exactly what is happening on the wire: whether DNS queries leave the interface, whether a TCP three-way handshake completes, or whether a peer sends `RST` or silently drops packets.

> [!WARNING]
> **Authorized Lab Capture Only**
>
> Only capture network traffic on your own lab machines and isolated virtual networks. Capturing traffic on shared, corporate, or unauthorized networks without explicit permission violates privacy and security policies.

## 1. Installation

```bash
# Headless Ubuntu servers (recommended: CLI tools only)
sudo apt update
sudo apt install -y tshark tcpdump

# Ubuntu desktop / GUI lab VM (includes Wireshark GUI)
sudo apt install -y wireshark
```

To allow a non-root lab user to capture packets with `wireshark`/`tshark`, select **Yes** when prompted during installation (or run `sudo usermod -aG wireshark "$USER"` and re-login).

## 2. Capturing Traffic on Headless Servers (`tcpdump` and `tshark`)

Capture on the lab interface (for example, `enp0s8` or `any`), write to a `.pcap` file, and inspect it locally or transfer to a Wireshark GUI workstation:

```bash
# Capture 50 packets on enp0s8 for SSH, DNS, or HTTP traffic and save to file
sudo tcpdump -i enp0s8 -nn -c 50 'port 22 or port 53 or port 80' -w /tmp/lab-capture.pcap

# Read the saved capture file in human-readable form
tcpdump -nn -r /tmp/lab-capture.pcap

# Live CLI capture with tshark using a display filter
sudo tshark -i enp0s8 -Y "dns or tcp.flags.syn == 1"
```

## 3. Useful Wireshark Display Filters

| Scenario | Wireshark / tshark Display Filter | What It Reveals |
| --- | --- | --- |
| **DNS queries & responses** | `dns` | Query names, `NXDOMAIN`/`SERVFAIL` codes, upstream latency |
| **DNS failures only** | `dns.flags.rcode != 0` | Non-zero DNS response errors |
| **TCP three-way handshake** | `tcp.flags.syn == 1` | Initial `SYN` and `SYN, ACK` packets |
| **Failed / refused connections** | `tcp.flags.reset == 1` | Immediate `RST` packets from closed port or active firewall |
| **TCP retransmissions** | `tcp.analysis.retransmission` | Packet loss, silent firewall `DROP`, or congestion |
| **HTTP traffic** | `http` | Unencrypted HTTP request methods and status codes (`200`, `404`, `500`) |
| **Specific host and port** | `ip.addr == 192.168.56.20 && tcp.port == 80` | Isolates traffic between client and Server 2 web service |
| **ICMP ping traffic** | `icmp` | Echo requests (`type 8`) and replies (`type 0`) or unreachable errors |

## 4. Practical Lab Capture Exercises

### Exercise A: Observe a TCP Three-Way Handshake
1. Start capture on Server 2:
   ```bash
   sudo tcpdump -i enp0s8 -nn -c 10 'host 192.168.56.10 and port 80' -w /tmp/handshake.pcap
   ```
2. From Server 1, connect to Server 2:
   ```bash
   curl -I http://192.168.56.20:80
   ```
3. Inspect in `tshark` (`tshark -r /tmp/handshake.pcap`) or Wireshark and verify:
   - Packet 1: `Client -> Server` `[SYN]`
   - Packet 2: `Server -> Client` `[SYN, ACK]`
   - Packet 3: `Client -> Server` `[ACK]`

### Exercise B: Distinguish `Connection Refused` (`RST`) vs. Firewall `DROP` (Retransmissions)
- **Refused (no daemon listening)**: Capture shows `SYN` followed immediately by `SYN-RST` (`tcp.flags.reset == 1`).
- **Dropped (UFW `deny` / security group block)**: Capture shows `SYN` repeated several times (`[TCP Retransmission]`) with **no reply** from the server.

### Exercise C: Inspect DNS Resolution
1. Run `sudo tshark -i any -f "port 53" -Y dns` in Terminal 1.
2. Run `dig @192.0.2.53 example.com` or `dig example.com` in Terminal 2.
3. Observe Standard query `A example.com` and the corresponding response or timeout.
