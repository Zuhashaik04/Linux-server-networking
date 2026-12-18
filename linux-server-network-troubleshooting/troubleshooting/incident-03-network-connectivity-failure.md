> **SIMULATED SCENARIO – outputs are illustrative examples, not captured from a real system.**

# 1. Incident 03: Network Connectivity Failure (Missing Gateway / Misconfigured Netplan)

## 2. Problem Description

After a lab network adjustment on `server1`, the host can ping `127.0.0.1` but loses connectivity to `server2` (`192.168.56.20`) and cannot reach external endpoints.

## 3. Symptoms

- `ping -c 2 192.168.56.20` returns `connect: Network is unreachable` or `100% packet loss`.
- `./scripts/network_connectivity_check.sh` reports failures for peer and HTTP targets.

## 4. Initial Investigation

1. Inspect interface link state (`ip -br link`) and IP assignments (`ip -br addr`).
2. Check the kernel routing table (`ip route`) and test `ip route get 192.168.56.20`.
3. Inspect `/etc/netplan/*.yaml` for subnet, gateway, or interface typos.

## 5. Commands Used

```bash
ip -br link
ip -br addr
ip route show
ip route get 192.168.56.20
./scripts/network_connectivity_check.sh --ping "127.0.0.1 192.168.56.20"
```

## 6. Expected Diagnostic Output

*Illustrative example output:*

```text
$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
enp0s8           DOWN
```

```text
$ ip route get 192.168.56.20
192.168.56.20 via 10.0.2.2 dev enp0s3 src 10.0.2.15 uid 1000
```

## 7. Root Cause

The host-only interface `enp0s8` (`192.168.56.10/24`) was administratively `DOWN` (or missing its Netplan IP configuration), causing traffic destined for `192.168.56.20` to fall back to the default NAT route (`enp0s3`) where the host-only subnet does not exist.

## 8. Resolution

1. Verify `/etc/netplan/01-lab-network.yaml` defines `enp0s8` with `192.168.56.10/24` (or bring up the link if only administratively down):
   ```bash
   sudo ip link set enp0s8 up
   ```
2. If edited in Netplan, validate and test safely with automatic rollback:
   ```bash
   sudo netplan try
   ```

## 9. Verification

```bash
ip -br addr show dev enp0s8
ip route get 192.168.56.20
./scripts/network_connectivity_check.sh --ping "127.0.0.1 192.168.56.20" --tcp "192.168.56.20:22"
```

Confirm `enp0s8` is `UP` with `192.168.56.10/24` and `ip route get 192.168.56.20` routes directly `dev enp0s8`.

## 10. Preventive Measures

- Always use `sudo netplan try` instead of `sudo netplan apply` on remote servers so broken changes auto-revert after 120 seconds.
- Keep a baseline diagnostic report (`./scripts/generate_diagnostic_report.sh`) from when the lab network was healthy.

---

### Safe Lab Reproduction & Revert

> [!WARNING]
> Only toggle the secondary host-only interface (`enp0s8`), never your active SSH management interface (`enp0s3`), unless using the local VM console.

- **Reproduce safely (via VM console or `enp0s3` SSH session):**
  ```bash
  sudo ip link set enp0s8 down
  ```
- **Revert:**
  ```bash
  sudo ip link set enp0s8 up
  ```
