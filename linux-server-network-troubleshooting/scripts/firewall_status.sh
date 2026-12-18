#!/usr/bin/env bash
# ==============================================================================
# Script:       firewall_status.sh
# Purpose:      Display UFW firewall service state and active rules in read-only
#               mode, handling non-root execution gracefully.
# Usage:        ./firewall_status.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  UFW is active and rules were inspected successfully
#   1  UFW is inactive or full rule inspection requires sudo privileges
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (ufw)
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"
DISABLE_COLOR=false

usage() {
    sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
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

if ! command -v ufw >/dev/null 2>&1; then
    echo "Error: Required command 'ufw' not found. Install with: sudo apt update && sudo apt install -y ufw" >&2
    exit 3
fi

echo "${C_BOLD}${C_CYAN}=== UFW Firewall Status ===${C_RESET}"

if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    svc_active=$(systemctl is-active ufw 2>/dev/null || echo "unknown")
    svc_enabled=$(systemctl is-enabled ufw 2>/dev/null || echo "unknown")
    echo "Systemd ufw unit: active=${svc_active}, enabled=${svc_enabled}"
fi

UFW_OUT=""
if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    UFW_OUT=$(ufw status verbose 2>&1)
    rc=$?
elif command -v sudo >/dev/null 2>&1 && sudo -n ufw status verbose >/dev/null 2>&1; then
    UFW_OUT=$(sudo -n ufw status verbose 2>&1)
    rc=$?
else
    echo
    echo "${C_YELLOW}[INFO]${C_RESET} Root privileges are required to view UFW rules and policies."
    echo "Run one of the following commands with sudo:"
    echo "  sudo $0"
    echo "  sudo ufw status verbose"
    exit 1
fi

echo
echo "$UFW_OUT"

if (( rc == 0 )) && grep -qi '^Status: active' <<< "$UFW_OUT"; then
    echo
    echo "${C_BOLD}--- Numbered Rules ---${C_RESET}"
    if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
        ufw status numbered
    else
        sudo -n ufw status numbered
    fi
    echo
    echo "${C_GREEN}[OK]${C_RESET} UFW firewall is active."
    exit 0
else
    echo
    echo "${C_YELLOW}[WARNING]${C_RESET} UFW firewall is inactive or did not report active status."
    exit 1
fi
