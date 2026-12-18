#!/usr/bin/env bash
# ==============================================================================
# Script:       memory_monitor.sh
# Purpose:      Check system RAM and swap utilization and warn when RAM usage
#               meets or exceeds the configured percentage threshold (default: 85%).
# Usage:        ./memory_monitor.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -t, --threshold <pct>   Warning threshold percentage 1-100 (default: 85)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  Memory utilization is below the threshold
#   1  Memory utilization meets or exceeds the threshold
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (free, awk) or unreadable /proc/meminfo
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

MEMORY_WARN_THRESHOLD=85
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

[[ -n "$CLI_THRESHOLD" ]] && MEMORY_WARN_THRESHOLD="$CLI_THRESHOLD"

if ! [[ "$MEMORY_WARN_THRESHOLD" =~ ^[0-9]+$ ]] || (( MEMORY_WARN_THRESHOLD < 1 || MEMORY_WARN_THRESHOLD > 100 )); then
    echo "Error: Threshold must be an integer between 1 and 100." >&2
    exit 2
fi

for cmd in free awk; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 3
    fi
done

if [[ ! -r /proc/meminfo ]]; then
    echo "Error: Cannot read /proc/meminfo on this system." >&2
    exit 3
fi

MEM_TOTAL_KB=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
MEM_AVAIL_KB=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)

if [[ -z "$MEM_TOTAL_KB" || -z "$MEM_AVAIL_KB" || "$MEM_TOTAL_KB" -le 0 ]]; then
    echo "Error: Unable to parse memory totals from /proc/meminfo." >&2
    exit 3
fi

MEM_USED_KB=$(( MEM_TOTAL_KB - MEM_AVAIL_KB ))
MEM_USED_PCT=$(( MEM_USED_KB * 100 / MEM_TOTAL_KB ))

echo "${C_BOLD}${C_CYAN}=== Memory Utilization Monitor (threshold: ${MEMORY_WARN_THRESHOLD}%) ===${C_RESET}"
free -h
echo
echo "Calculated RAM Usage: ${MEM_USED_PCT}% ($(( MEM_USED_KB / 1024 )) MiB used of $(( MEM_TOTAL_KB / 1024 )) MiB total)"

if (( MEM_USED_PCT >= MEMORY_WARN_THRESHOLD )); then
    echo "${C_YELLOW}[WARNING]${C_RESET} Memory usage (${MEM_USED_PCT}%) meets or exceeds ${MEMORY_WARN_THRESHOLD}%."
    exit 1
else
    echo "${C_GREEN}[OK]${C_RESET} Memory usage (${MEM_USED_PCT}%) is below ${MEMORY_WARN_THRESHOLD}%."
    exit 0
fi
