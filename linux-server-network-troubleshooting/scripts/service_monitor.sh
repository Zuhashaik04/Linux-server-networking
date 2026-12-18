#!/usr/bin/env bash
# ==============================================================================
# Script:       service_monitor.sh
# Purpose:      Check systemd service status (active and enabled state) for
#               selected services (defaults: ssh and ufw).
# Usage:        ./service_monitor.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -s, --services <list>   Space- or comma-separated service names (e.g. "ssh ufw")
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  All monitored services are active
#   1  One or more monitored services are inactive, failed, or not found
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (systemctl)
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

SERVICES_TO_CHECK="ssh ufw"
CLI_SERVICES=""
DISABLE_COLOR=false

usage() {
    sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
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
        -s|--services)
            [[ -z "${2:-}" ]] && { echo "Error: --services requires one or more service names." >&2; exit 2; }
            CLI_SERVICES="${2//,/ }"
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

[[ -n "$CLI_SERVICES" ]] && SERVICES_TO_CHECK="$CLI_SERVICES"

if ! command -v systemctl >/dev/null 2>&1; then
    echo "Error: Required command 'systemctl' not found." >&2
    exit 3
fi

if [[ ! -d /run/systemd/system ]]; then
    echo "Error: systemd does not appear to be running as PID 1 on this host." >&2
    exit 3
fi

echo "${C_BOLD}${C_CYAN}=== Service Status Monitor ===${C_RESET}"
printf "%-20s %-14s %-14s %s\n" "Service" "Active" "Enabled" "Note"

ISSUES=0
for svc in $SERVICES_TO_CHECK; do
    active_state=$(systemctl is-active "$svc" 2>/dev/null || true)
    enabled_state=$(systemctl is-enabled "$svc" 2>/dev/null || true)
    [[ -z "$active_state" ]] && active_state="unknown"
    [[ -z "$enabled_state" ]] && enabled_state="unknown"

    if [[ "$active_state" == "active" ]]; then
        printf "${C_GREEN}%-20s %-14s %-14s %s${C_RESET}\n" "$svc" "$active_state" "$enabled_state" "Running"
    else
        note="Check logs: journalctl -u ${svc} -n 50 --no-pager"
        printf "${C_RED}%-20s %-14s %-14s %s${C_RESET}\n" "$svc" "$active_state" "$enabled_state" "$note"
        ((ISSUES++))
    fi
done

echo
if (( ISSUES == 0 )); then
    echo "${C_GREEN}[OK]${C_RESET} All monitored services are active."
    exit 0
else
    echo "${C_RED}[WARNING]${C_RESET} ${ISSUES} service(s) are not active."
    exit 1
fi
