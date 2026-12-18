#!/usr/bin/env bash
# ==============================================================================
# Script:       port_scanner.sh
# Purpose:      Safe, rate-limited TCP port checker for authorized lab systems
#               using bash /dev/tcp (or nc) without nmap.
# Usage:        ./port_scanner.sh --i-am-authorized [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -H, --host <target>     Target IP or hostname (default: 127.0.0.1)
#   -p, --ports <list>      Comma-separated ports or short range (e.g. 22,80,443 or 20-25)
#   -t, --timeout <sec>     TCP connect timeout per port (default: 1)
#   --delay <sec>           Rate-limit delay between probes (default: 0.1)
#   --allowlist <file>      File with authorized non-RFC1918 targets (one per line)
#   --i-am-authorized       Required explicit confirmation of target authorization
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  Scan completed cleanly
#   1  Target rejected by authorization policy or scan error
#   2  Invalid CLI usage or missing --i-am-authorized flag
#   3  Missing required dependency (timeout)
# Security Policy:
#   - Permits localhost (127.0.0.0/8, ::1) and RFC1918 private ranges by default.
#   - Any other target MUST appear in an explicit allowlist file.
#   - Enforces a maximum port count limit and inter-probe rate limiting.
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

DEFAULT_SCAN_HOST="127.0.0.1"
DEFAULT_SCAN_PORTS="22,80,443"
PORT_SCAN_TIMEOUT=1
PORT_SCAN_MAX_PORTS=20
PORT_SCAN_DELAY_SEC="0.1"
PORT_SCAN_ALLOWLIST_FILE=""

CLI_HOST=""
CLI_PORTS=""
CLI_TIMEOUT=""
CLI_DELAY=""
CLI_ALLOWLIST=""
AUTHORIZED_FLAG=false
DISABLE_COLOR=false
HARD_MAX_PORTS=100

usage() {
    sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'
}

setup_colors() {
    if [[ "$DISABLE_COLOR" == true || -n "${NO_COLOR:-}" || ! -t 1 ]]; then
        C_RESET="" C_BOLD="" C_GREEN="" C_YELLOW="" C_RED="" C_CYAN=""
    else
        C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_GREEN=$'\033[32m'
        C_YELLOW=$'\033[33m' C_RED=$'\033[31m' C_CYAN=$'\033[36m'
    fi
}

is_rfc1918_or_loopback_ip() {
    local ip="$1"
    if [[ "$ip" == "::1" ]]; then
        return 0
    fi
    if ! [[ "$ip" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]]; then
        return 1
    fi
    local o1="${BASH_REMATCH[1]}" o2="${BASH_REMATCH[2]}" o3="${BASH_REMATCH[3]}" o4="${BASH_REMATCH[4]}"
    (( o1 <= 255 && o2 <= 255 && o3 <= 255 && o4 <= 255 )) || return 1

    # 127.0.0.0/8 (loopback)
    (( o1 == 127 )) && return 0
    # 10.0.0.0/8 (RFC1918)
    (( o1 == 10 )) && return 0
    # 172.16.0.0/12 (RFC1918)
    (( o1 == 172 && o2 >= 16 && o2 <= 31 )) && return 0
    # 192.168.0.0/16 (RFC1918)
    (( o1 == 192 && o2 == 168 )) && return 0

    return 1
}

in_allowlist_file() {
    local target="$1" file="$2"
    [[ -z "$file" || ! -r "$file" ]] && return 1
    grep -Fxq "$target" <(sed 's/#.*//; s/^[[:space:]]*//; s/[[:space:]]*$//' "$file" | sed '/^$/d')
}

is_target_authorized() {
    local target="$1" allowfile="$2"
    if [[ "$target" == "localhost" || "$target" == "::1" ]]; then
        return 0
    fi
    if is_rfc1918_or_loopback_ip "$target"; then
        return 0
    fi
    if in_allowlist_file "$target" "$allowfile"; then
        return 0
    fi
    return 1
}

expand_ports() {
    local spec="$1"
    local -a out=()
    IFS=',' read -ra tokens <<< "$spec"
    for tok in "${tokens[@]}"; do
        if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            local start="${BASH_REMATCH[1]}" end="${BASH_REMATCH[2]}"
            if (( start < 1 || end > 65535 || start > end )); then
                echo "Error: Invalid port range '$tok'." >&2
                exit 2
            fi
            for ((p = start; p <= end; p++)); do
                out+=("$p")
            done
        elif [[ "$tok" =~ ^[0-9]+$ ]] && (( tok >= 1 && tok <= 65535 )); then
            out+=("$tok")
        else
            echo "Error: Invalid port specification '$tok'." >&2
            exit 2
        fi
    done
    printf '%s\n' "${out[@]}"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--config)
            [[ -z "${2:-}" ]] && { echo "Error: --config requires a file path." >&2; exit 2; }
            CONFIG_FILE="$2"
            shift 2
            ;;
        -H|--host)
            [[ -z "${2:-}" ]] && { echo "Error: --host requires an IP or hostname." >&2; exit 2; }
            CLI_HOST="$2"
            shift 2
            ;;
        -p|--ports)
            [[ -z "${2:-}" ]] && { echo "Error: --ports requires a port list or range." >&2; exit 2; }
            CLI_PORTS="$2"
            shift 2
            ;;
        -t|--timeout)
            [[ -z "${2:-}" ]] && { echo "Error: --timeout requires seconds." >&2; exit 2; }
            CLI_TIMEOUT="$2"
            shift 2
            ;;
        --delay)
            [[ -z "${2:-}" ]] && { echo "Error: --delay requires seconds." >&2; exit 2; }
            CLI_DELAY="$2"
            shift 2
            ;;
        --allowlist)
            [[ -z "${2:-}" ]] && { echo "Error: --allowlist requires a file path." >&2; exit 2; }
            CLI_ALLOWLIST="$2"
            shift 2
            ;;
        --i-am-authorized)
            AUTHORIZED_FLAG=true
            shift
            ;;
        --no-color)
            DISABLE_COLOR=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Error: Unknown option '$1'. Use --help for usage." >&2
            exit 2
            ;;
    esac
done

setup_colors

if [[ "$CONFIG_FILE" != "$DEFAULT_CONFIG" && ! -f "$CONFIG_FILE" ]]; then
    echo "Error: Config file not found: $CONFIG_FILE" >&2
    exit 2
fi
if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$CONFIG_FILE"
fi

TARGET_HOST="${CLI_HOST:-$DEFAULT_SCAN_HOST}"
TARGET_PORTS="${CLI_PORTS:-$DEFAULT_SCAN_PORTS}"
SCAN_TIMEOUT="${CLI_TIMEOUT:-$PORT_SCAN_TIMEOUT}"
SCAN_DELAY="${CLI_DELAY:-$PORT_SCAN_DELAY_SEC}"
ALLOWLIST_FILE="${CLI_ALLOWLIST:-$PORT_SCAN_ALLOWLIST_FILE}"

if ! [[ "$TARGET_HOST" =~ ^[a-zA-Z0-9.:-]+$ ]]; then
    echo "Error: Invalid host format '$TARGET_HOST'." >&2
    exit 2
fi

if [[ "$AUTHORIZED_FLAG" != true ]]; then
    echo "Error: Explicit authorization confirmation is required." >&2
    echo "Only scan systems you own or have written permission to test." >&2
    echo "Re-run with --i-am-authorized (see --help for details)." >&2
    exit 2
fi

if ! command -v timeout >/dev/null 2>&1; then
    echo "Error: Required command 'timeout' (coreutils) not found." >&2
    exit 3
fi

if ! [[ "$SCAN_TIMEOUT" =~ ^[0-9]+$ ]] || (( SCAN_TIMEOUT < 1 )); then
    echo "Error: --timeout must be a positive integer." >&2
    exit 2
fi

if ! [[ "$SCAN_DELAY" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    echo "Error: --delay must be a non-negative number (e.g. 0.1)." >&2
    exit 2
fi

if ! is_target_authorized "$TARGET_HOST" "$ALLOWLIST_FILE"; then
    echo "${C_RED}[DENIED]${C_RESET} Target '$TARGET_HOST' is not localhost/RFC1918 and is not in the allowlist." >&2
    echo "To scan a non-RFC1918 lab host you own, add it to an allowlist file and pass --allowlist <file>." >&2
    exit 1
fi

mapfile -t PORT_LIST < <(expand_ports "$TARGET_PORTS")
MAX_ALLOWED="$PORT_SCAN_MAX_PORTS"
(( MAX_ALLOWED > HARD_MAX_PORTS )) && MAX_ALLOWED="$HARD_MAX_PORTS"

if (( ${#PORT_LIST[@]} == 0 )); then
    echo "Error: No valid ports specified." >&2
    exit 2
fi
if (( ${#PORT_LIST[@]} > MAX_ALLOWED )); then
    echo "Error: Port count (${#PORT_LIST[@]}) exceeds safety limit of ${MAX_ALLOWED} ports per run." >&2
    exit 2
fi

echo "${C_BOLD}${C_CYAN}=== Authorized TCP Port Check ===${C_RESET}"
echo "${C_YELLOW}NOTICE:${C_RESET} Authorized lab use only. Scanning ${TARGET_HOST} (${#PORT_LIST[@]} port(s), delay=${SCAN_DELAY}s, timeout=${SCAN_TIMEOUT}s)."
echo

OPEN_COUNT=0
for idx in "${!PORT_LIST[@]}"; do
    port="${PORT_LIST[$idx]}"
    if timeout "$SCAN_TIMEOUT" bash -c "exec 3<>/dev/tcp/${TARGET_HOST}/${port}" 2>/dev/null; then
        echo "  ${C_GREEN}[OPEN]${C_RESET}   ${TARGET_HOST}:${port}"
        ((OPEN_COUNT++))
    else
        echo "  [CLOSED] ${TARGET_HOST}:${port}"
    fi
    if (( idx + 1 < ${#PORT_LIST[@]} )); then
        sleep "$SCAN_DELAY"
    fi
done

echo
echo "Scan complete: ${OPEN_COUNT}/${#PORT_LIST[@]} port(s) open on ${TARGET_HOST}."
exit 0
