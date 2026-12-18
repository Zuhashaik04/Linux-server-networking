#!/usr/bin/env bash
# ==============================================================================
# Script:       system_health_check.sh
# Purpose:      Collect and display a read-only overview of Ubuntu host health:
#               hostname, OS, kernel, uptime, CPU load, memory, and disk usage.
# Usage:        ./system_health_check.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   --disk-warn <percent>   Disk usage warning threshold (default: 80)
#   --mem-warn <percent>    Memory usage warning threshold (default: 85)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  All checks passed below warning thresholds
#   1  One or more resource thresholds exceeded
#   2  Invalid CLI usage or argument
#   3  Missing required dependency
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_CONFIG="${SCRIPT_DIR}/../configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

DISK_WARN_THRESHOLD=80
MEMORY_WARN_THRESHOLD=85
CLI_DISK_WARN=""
CLI_MEM_WARN=""
DISABLE_COLOR=false

usage() {
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
}

setup_colors() {
    if [[ "$DISABLE_COLOR" == true || -n "${NO_COLOR:-}" || ! -t 1 ]]; then
        C_RESET="" C_BOLD="" C_GREEN="" C_YELLOW="" C_RED="" C_CYAN=""
    else
        C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_GREEN=$'\033[32m'
        C_YELLOW=$'\033[33m' C_RED=$'\033[31m' C_CYAN=$'\033[36m'
    fi
}

require_cmd() {
    local cmd="$1"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 3
    fi
}

load_config() {
    local cfg="$1"
    if [[ -f "$cfg" ]]; then
        # shellcheck disable=SC1090
        source "$cfg"
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--config)
            [[ -z "${2:-}" ]] && { echo "Error: --config requires a file path." >&2; exit 2; }
            CONFIG_FILE="$2"
            shift 2
            ;;
        --disk-warn)
            [[ -z "${2:-}" ]] && { echo "Error: --disk-warn requires a percentage." >&2; exit 2; }
            CLI_DISK_WARN="$2"
            shift 2
            ;;
        --mem-warn)
            [[ -z "${2:-}" ]] && { echo "Error: --mem-warn requires a percentage." >&2; exit 2; }
            CLI_MEM_WARN="$2"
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
load_config "$CONFIG_FILE"

[[ -n "$CLI_DISK_WARN" ]] && DISK_WARN_THRESHOLD="$CLI_DISK_WARN"
[[ -n "$CLI_MEM_WARN" ]] && MEMORY_WARN_THRESHOLD="$CLI_MEM_WARN"

if ! [[ "$DISK_WARN_THRESHOLD" =~ ^[0-9]+$ ]] || (( DISK_WARN_THRESHOLD < 1 || DISK_WARN_THRESHOLD > 100 )); then
    echo "Error: Invalid disk threshold '$DISK_WARN_THRESHOLD'. Must be 1-100." >&2
    exit 2
fi
if ! [[ "$MEMORY_WARN_THRESHOLD" =~ ^[0-9]+$ ]] || (( MEMORY_WARN_THRESHOLD < 1 || MEMORY_WARN_THRESHOLD > 100 )); then
    echo "Error: Invalid memory threshold '$MEMORY_WARN_THRESHOLD'. Must be 1-100." >&2
    exit 2
fi

for cmd in uname hostname uptime free df awk; do
    require_cmd "$cmd"
done

WARN_COUNT=0

echo "${C_BOLD}${C_CYAN}=== System Health Check ===${C_RESET}"
echo "Timestamp : $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "Hostname  : $(hostname -f 2>/dev/null || hostname)"

if [[ -r /etc/os-release ]]; then
    OS_NAME=$(awk -F= '/^PRETTY_NAME=/{gsub(/"/,"",$2); print $2}' /etc/os-release)
    echo "OS        : ${OS_NAME:-Unknown}"
else
    echo "OS        : $(uname -s)"
fi

echo "Kernel    : $(uname -r) ($(uname -m))"
echo "Uptime    : $(uptime -p 2>/dev/null || uptime)"

if [[ -r /proc/loadavg ]]; then
    read -r l1 l5 l15 _ < /proc/loadavg
    CPU_CORES=$(nproc 2>/dev/null || echo 1)
    echo "CPU Load  : 1m=${l1}  5m=${l5}  15m=${l15}  (cores: ${CPU_CORES})"
else
    echo "CPU Load  : $(uptime | awk -F'load average:' '{print $2}')"
fi

echo
echo "${C_BOLD}--- Memory Usage ---${C_RESET}"
free -h

if [[ -r /proc/meminfo ]]; then
    MEM_TOTAL_KB=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
    MEM_AVAIL_KB=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
    if [[ -n "$MEM_TOTAL_KB" && -n "$MEM_AVAIL_KB" && "$MEM_TOTAL_KB" -gt 0 ]]; then
        MEM_USED_PCT=$(( (MEM_TOTAL_KB - MEM_AVAIL_KB) * 100 / MEM_TOTAL_KB ))
        if (( MEM_USED_PCT >= MEMORY_WARN_THRESHOLD )); then
            echo "${C_YELLOW}[WARN]${C_RESET} Memory utilization is ${MEM_USED_PCT}% (threshold: ${MEMORY_WARN_THRESHOLD}%)"
            ((WARN_COUNT++))
        else
            echo "${C_GREEN}[OK]${C_RESET} Memory utilization is ${MEM_USED_PCT}% (threshold: ${MEMORY_WARN_THRESHOLD}%)"
        fi
    fi
fi

echo
echo "${C_BOLD}--- Disk Usage ---${C_RESET}"
df -h -P -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null || df -h -P

while IFS= read -r line; do
    pct=$(awk '{print $5}' <<< "$line" | tr -d '%')
    mnt=$(awk '{print $6}' <<< "$line")
    if [[ "$pct" =~ ^[0-9]+$ ]] && (( pct >= DISK_WARN_THRESHOLD )); then
        echo "${C_YELLOW}[WARN]${C_RESET} Filesystem '$mnt' is at ${pct}% (threshold: ${DISK_WARN_THRESHOLD}%)"
        ((WARN_COUNT++))
    fi
done < <(df -P -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk 'NR>1')

if (( WARN_COUNT == 0 )); then
    echo "${C_GREEN}[OK]${C_RESET} All monitored filesystems are below ${DISK_WARN_THRESHOLD}%."
    exit 0
else
    echo "${C_RED}[WARNING]${C_RESET} ${WARN_COUNT} threshold warning(s) detected."
    exit 1
fi
