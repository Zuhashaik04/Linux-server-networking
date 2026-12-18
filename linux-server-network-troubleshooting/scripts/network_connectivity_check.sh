#!/usr/bin/env bash
# ==============================================================================
# Script:       network_connectivity_check.sh
# Purpose:      Perform read-only ICMP ping, TCP port, and HTTP/HTTPS checks
#               against configurable lab targets with explicit timeouts.
# Usage:        ./network_connectivity_check.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   --ping <targets>        Space-separated IPs/hosts for ICMP ping
#   --tcp <host:port,...>   Space- or comma-separated host:port TCP targets
#   --http <urls>           Space-separated HTTP/HTTPS URLs for curl checks
#   --timeout <seconds>     Timeout per check (default: from config or 3)
#   --count <n>             ICMP ping packet count (default: from config or 2)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  All configured connectivity checks succeeded
#   1  One or more connectivity checks failed
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (ping, nc, curl)
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

PING_TARGETS="127.0.0.1"
PING_COUNT=2
PING_TIMEOUT=2
TCP_CHECK_TARGETS="127.0.0.1:22 example.com:443"
HTTP_CHECK_URLS="https://example.com"
HTTP_TIMEOUT=5

CLI_PING=""
CLI_TCP=""
CLI_HTTP=""
CLI_TIMEOUT=""
CLI_COUNT=""
DISABLE_COLOR=false

usage() {
    sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
}

setup_colors() {
    if [[ "$DISABLE_COLOR" == true || -n "${NO_COLOR:-}" || ! -t 1 ]]; then
        C_RESET="" C_BOLD="" C_GREEN="" C_RED="" C_CYAN=""
    else
        C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_GREEN=$'\033[32m'
        C_RED=$'\033[31m' C_CYAN=$'\033[36m'
    fi
}

require_cmd() {
    local cmd="$1" pkg="$2"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found. Install with: sudo apt update && sudo apt install -y $pkg" >&2
        exit 3
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--config)
            [[ -z "${2:-}" ]] && { echo "Error: --config requires a file path." >&2; exit 2; }
            CONFIG_FILE="$2"
            shift 2
            ;;
        --ping)
            [[ -z "${2:-}" ]] && { echo "Error: --ping requires target(s)." >&2; exit 2; }
            CLI_PING="$2"
            shift 2
            ;;
        --tcp)
            [[ -z "${2:-}" ]] && { echo "Error: --tcp requires host:port target(s)." >&2; exit 2; }
            CLI_TCP="${2//,/ }"
            shift 2
            ;;
        --http)
            [[ -z "${2:-}" ]] && { echo "Error: --http requires URL(s)." >&2; exit 2; }
            CLI_HTTP="$2"
            shift 2
            ;;
        --timeout)
            [[ -z "${2:-}" ]] && { echo "Error: --timeout requires seconds." >&2; exit 2; }
            CLI_TIMEOUT="$2"
            shift 2
            ;;
        --count)
            [[ -z "${2:-}" ]] && { echo "Error: --count requires an integer." >&2; exit 2; }
            CLI_COUNT="$2"
            shift 2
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

[[ -n "$CLI_PING" ]] && PING_TARGETS="$CLI_PING"
[[ -n "$CLI_TCP" ]] && TCP_CHECK_TARGETS="$CLI_TCP"
[[ -n "$CLI_HTTP" ]] && HTTP_CHECK_URLS="$CLI_HTTP"
if [[ -n "$CLI_TIMEOUT" ]]; then
    PING_TIMEOUT="$CLI_TIMEOUT"
    HTTP_TIMEOUT="$CLI_TIMEOUT"
fi
[[ -n "$CLI_COUNT" ]] && PING_COUNT="$CLI_COUNT"

for num in "$PING_COUNT" "$PING_TIMEOUT" "$HTTP_TIMEOUT"; do
    if ! [[ "$num" =~ ^[0-9]+$ ]] || (( num < 1 )); then
        echo "Error: Count and timeout values must be positive integers." >&2
        exit 2
    fi
done

require_cmd ping "iputils-ping"
require_cmd nc "netcat-openbsd"
require_cmd curl "curl"

FAILURES=0

echo "${C_BOLD}${C_CYAN}=== Network Connectivity Check ===${C_RESET}"

echo "${C_BOLD}[1/3] ICMP Ping Checks (count=${PING_COUNT}, timeout=${PING_TIMEOUT}s)${C_RESET}"
for target in $PING_TARGETS; do
    if ping -c "$PING_COUNT" -W "$PING_TIMEOUT" "$target" >/dev/null 2>&1; then
        echo "  ${C_GREEN}[PASS]${C_RESET} ICMP reachable: $target"
    else
        echo "  ${C_RED}[FAIL]${C_RESET} ICMP unreachable: $target"
        ((FAILURES++))
    fi
done

echo
echo "${C_BOLD}[2/3] TCP Port Checks (timeout=${PING_TIMEOUT}s)${C_RESET}"
for entry in $TCP_CHECK_TARGETS; do
    host="${entry%:*}"
    port="${entry##*:}"
    if [[ -z "$host" || -z "$port" || "$host" == "$entry" ]] || ! [[ "$port" =~ ^[0-9]+$ ]]; then
        echo "  ${C_RED}[FAIL]${C_RESET} Invalid TCP target format '$entry' (expected host:port)"
        ((FAILURES++))
        continue
    fi
    if nc -z -w "$PING_TIMEOUT" "$host" "$port" >/dev/null 2>&1; then
        echo "  ${C_GREEN}[PASS]${C_RESET} TCP open: ${host}:${port}"
    else
        echo "  ${C_RED}[FAIL]${C_RESET} TCP closed/unreachable: ${host}:${port}"
        ((FAILURES++))
    fi
done

echo
echo "${C_BOLD}[3/3] HTTP/HTTPS Checks (timeout=${HTTP_TIMEOUT}s)${C_RESET}"
for url in $HTTP_CHECK_URLS; do
    http_code=$(curl -sS -o /dev/null -w "%{http_code}" --connect-timeout "$HTTP_TIMEOUT" --max-time "$((HTTP_TIMEOUT * 2))" "$url" 2>/dev/null)
    curl_rc=$?
    if (( curl_rc == 0 )) && [[ "$http_code" =~ ^[23][0-9][0-9]$ ]]; then
        echo "  ${C_GREEN}[PASS]${C_RESET} HTTP ${http_code}: $url"
    else
        echo "  ${C_RED}[FAIL]${C_RESET} HTTP check failed (exit=${curl_rc}, code=${http_code:-000}): $url"
        ((FAILURES++))
    fi
done

echo
if (( FAILURES == 0 )); then
    echo "${C_GREEN}[OK]${C_RESET} All connectivity checks passed."
    exit 0
else
    echo "${C_RED}[FAILED]${C_RESET} ${FAILURES} connectivity check(s) failed."
    exit 1
fi
