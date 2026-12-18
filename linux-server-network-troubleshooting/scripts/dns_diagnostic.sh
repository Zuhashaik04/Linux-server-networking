#!/usr/bin/env bash
# ==============================================================================
# Script:       dns_diagnostic.sh
# Purpose:      Inspect active DNS resolver settings and test A/AAAA record
#               resolution for a list of domains using dig.
# Usage:        ./dns_diagnostic.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -d, --domains <list>    Space-separated domains to resolve
#   -s, --server <ip>       Specific DNS resolver IP to query (e.g. 127.0.0.53)
#   --timeout <seconds>     Query timeout in seconds (default: from config or 3)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  All domain lookups succeeded
#   1  One or more DNS lookups failed
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (dig)
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

DNS_TEST_DOMAINS="example.com example.org"
DNS_SERVER=""
DNS_TIMEOUT=3

CLI_DOMAINS=""
CLI_SERVER=""
CLI_TIMEOUT=""
DISABLE_COLOR=false

usage() {
    sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
}

setup_colors() {
    if [[ "$DISABLE_COLOR" == true || -n "${NO_COLOR:-}" || ! -t 1 ]]; then
        C_RESET="" C_BOLD="" C_GREEN="" C_YELLOW="" C_RED="" C_CYAN=""
    else
        C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_GREEN=$'\033[32m'
        C_YELLOW=$'\033[33m' C_RED=$'\033[31m' C_CYAN=$'\033[36m'
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--config)
            [[ -z "${2:-}" ]] && { echo "Error: --config requires a file path." >&2; exit 2; }
            CONFIG_FILE="$2"
            shift 2
            ;;
        -d|--domains)
            [[ -z "${2:-}" ]] && { echo "Error: --domains requires at least one domain." >&2; exit 2; }
            CLI_DOMAINS="$2"
            shift 2
            ;;
        -s|--server)
            [[ -z "${2:-}" ]] && { echo "Error: --server requires a DNS server IP." >&2; exit 2; }
            CLI_SERVER="$2"
            shift 2
            ;;
        --timeout)
            [[ -z "${2:-}" ]] && { echo "Error: --timeout requires seconds." >&2; exit 2; }
            CLI_TIMEOUT="$2"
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

[[ -n "$CLI_DOMAINS" ]] && DNS_TEST_DOMAINS="$CLI_DOMAINS"
[[ -n "$CLI_SERVER" ]] && DNS_SERVER="$CLI_SERVER"
[[ -n "$CLI_TIMEOUT" ]] && DNS_TIMEOUT="$CLI_TIMEOUT"

if ! [[ "$DNS_TIMEOUT" =~ ^[0-9]+$ ]] || (( DNS_TIMEOUT < 1 )); then
    echo "Error: --timeout must be a positive integer." >&2
    exit 2
fi

if ! command -v dig >/dev/null 2>&1; then
    echo "Error: Required command 'dig' not found. Install with: sudo apt update && sudo apt install -y dnsutils" >&2
    exit 3
fi

echo "${C_BOLD}${C_CYAN}=== DNS Diagnostic Check ===${C_RESET}"
echo "${C_BOLD}--- Active Resolver Configuration ---${C_RESET}"

if [[ -n "$DNS_SERVER" ]]; then
    echo "Using explicit DNS server override: $DNS_SERVER"
else
    if command -v resolvectl >/dev/null 2>&1; then
        resolvectl dns 2>/dev/null || true
    fi
    if [[ -r /etc/resolv.conf ]]; then
        echo "Nameservers in /etc/resolv.conf:"
        grep -E '^(nameserver|search|domain)' /etc/resolv.conf 2>/dev/null || echo "  (none found)"
    else
        echo "${C_YELLOW}[WARN]${C_RESET} /etc/resolv.conf is missing or unreadable."
    fi
fi

echo
echo "${C_BOLD}--- Domain Resolution Tests (timeout=${DNS_TIMEOUT}s) ---${C_RESET}"

FAILURES=0
for domain in $DNS_TEST_DOMAINS; do
    dig_args=("+short" "+time=${DNS_TIMEOUT}" "+tries=1" "$domain" "A")
    [[ -n "$DNS_SERVER" ]] && dig_args=("@${DNS_SERVER}" "${dig_args[@]}")

    result=$(dig "${dig_args[@]}" 2>&1)
    rc=$?

    # Filter out comment/warning lines; verify at least one answer line exists
    answers=$(grep -v '^;' <<< "$result" | sed '/^[[:space:]]*$/d')
    if (( rc == 0 )) && [[ -n "$answers" ]]; then
        first_line=$(head -n 1 <<< "$answers")
        server_used=$(dig ${DNS_SERVER:+"@${DNS_SERVER}"} +noall +comments "$domain" 2>/dev/null | awk -F'SERVER: ' '/SERVER:/{print $2}' | awk '{print $1}')
        echo "  ${C_GREEN}[PASS]${C_RESET} ${domain} -> ${first_line} (resolver: ${server_used:-system})"
    else
        echo "  ${C_RED}[FAIL]${C_RESET} ${domain} failed to resolve (exit=${rc})"
        [[ -n "$result" ]] && echo "         Detail: $(head -n 1 <<< "$result")"
        ((FAILURES++))
    fi
done

echo
if (( FAILURES == 0 )); then
    echo "${C_GREEN}[OK]${C_RESET} All DNS queries resolved successfully."
    exit 0
else
    echo "${C_RED}[FAILED]${C_RESET} ${FAILURES} DNS query/queries failed."
    exit 1
fi
