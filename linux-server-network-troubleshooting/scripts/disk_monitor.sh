#!/usr/bin/env bash
# ==============================================================================
# Script:       disk_monitor.sh
# Purpose:      Check local filesystem usage and warn when any mount exceeds
#               the configured percentage threshold (default: 80%).
# Usage:        ./disk_monitor.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -t, --threshold <pct>   Warning threshold percentage 1-100 (default: 80)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  All monitored filesystems are below the threshold
#   1  One or more filesystems meet or exceed the threshold
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (df, awk)
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

DISK_WARN_THRESHOLD=80
CLI_THRESHOLD=""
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
        -t|--threshold)
            [[ -z "${2:-}" ]] && { echo "Error: --threshold requires a percentage." >&2; exit 2; }
            CLI_THRESHOLD="$2"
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

[[ -n "$CLI_THRESHOLD" ]] && DISK_WARN_THRESHOLD="$CLI_THRESHOLD"

if ! [[ "$DISK_WARN_THRESHOLD" =~ ^[0-9]+$ ]] || (( DISK_WARN_THRESHOLD < 1 || DISK_WARN_THRESHOLD > 100 )); then
    echo "Error: Threshold must be an integer between 1 and 100." >&2
    exit 2
fi

for cmd in df awk; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 3
    fi
done

echo "${C_BOLD}${C_CYAN}=== Disk Utilization Monitor (threshold: ${DISK_WARN_THRESHOLD}%) ===${C_RESET}"
printf "%-25s %-8s %-8s %-8s %-6s %s\n" "Filesystem" "Size" "Used" "Avail" "Use%" "Mounted on"

ALERTS=0
while IFS= read -r line; do
    fs=$(awk '{print $1}' <<< "$line")
    size=$(awk '{print $2}' <<< "$line")
    used=$(awk '{print $3}' <<< "$line")
    avail=$(awk '{print $4}' <<< "$line")
    pct_str=$(awk '{print $5}' <<< "$line")
    mnt=$(awk '{print $6}' <<< "$line")
    pct=${pct_str%\%}

    if [[ "$pct" =~ ^[0-9]+$ ]] && (( pct >= DISK_WARN_THRESHOLD )); then
        printf "${C_RED}%-25s %-8s %-8s %-8s %-6s %s [WARN]${C_RESET}\n" "$fs" "$size" "$used" "$avail" "$pct_str" "$mnt"
        ((ALERTS++))
    else
        printf "%-25s %-8s %-8s %-8s %-6s %s\n" "$fs" "$size" "$used" "$avail" "$pct_str" "$mnt"
    fi
done < <(df -h -P -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk 'NR>1')

echo
if (( ALERTS == 0 )); then
    echo "${C_GREEN}[OK]${C_RESET} All monitored filesystems are under ${DISK_WARN_THRESHOLD}%."
    exit 0
else
    echo "${C_YELLOW}[WARNING]${C_RESET} ${ALERTS} filesystem(s) at or above ${DISK_WARN_THRESHOLD}%."
    exit 1
fi
