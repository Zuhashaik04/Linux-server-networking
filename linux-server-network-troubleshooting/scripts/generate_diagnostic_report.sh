#!/usr/bin/env bash
# ==============================================================================
# Script:       generate_diagnostic_report.sh
# Purpose:      Generate a timestamped system and network diagnostic report in
#               reports/ (git-ignored) for troubleshooting documentation.
# Usage:        ./generate_diagnostic_report.sh [OPTIONS]
# Options:
#   -c, --config <file>     Path to diagnostic config file
#   -o, --output-dir <dir>  Output directory (default: reports/ in repo root)
#   --no-color              Disable ANSI colored output
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  Report generated (all checks reported cleanly)
#   1  Report generated, but one or more diagnostic checks reported warnings/failures
#   2  Invalid CLI usage or argument
#   3  Missing core dependency
# Security Note:
#   Generated reports contain IP addresses, hostnames, routes, and open ports.
#   Review and redact sensitive data before sharing.
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DEFAULT_CONFIG="${REPO_ROOT}/configurations/network/network-diagnostic.conf"
CONFIG_FILE="$DEFAULT_CONFIG"

REPORT_DIR="reports"
CLI_OUT_DIR=""
DISABLE_COLOR=false

usage() {
    sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
}

setup_colors() {
    if [[ "$DISABLE_COLOR" == true || -n "${NO_COLOR:-}" || ! -t 1 ]]; then
        C_RESET="" C_BOLD="" C_GREEN="" C_YELLOW="" C_CYAN=""
    else
        C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_GREEN=$'\033[32m'
        C_YELLOW=$'\033[33m' C_CYAN=$'\033[36m'
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--config)
            [[ -z "${2:-}" ]] && { echo "Error: --config requires a file path." >&2; exit 2; }
            CONFIG_FILE="$2"
            shift 2
            ;;
        -o|--output-dir)
            [[ -z "${2:-}" ]] && { echo "Error: --output-dir requires a directory path." >&2; exit 2; }
            CLI_OUT_DIR="$2"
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

for cmd in uname hostname date df free; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 3
    fi
done

TARGET_DIR="${CLI_OUT_DIR:-$REPORT_DIR}"
if [[ "$TARGET_DIR" != /* ]]; then
    TARGET_DIR="${REPO_ROOT}/${TARGET_DIR}"
fi

mkdir -p "$TARGET_DIR" || { echo "Error: Cannot create output directory '$TARGET_DIR'." >&2; exit 1; }

TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
REPORT_FILE="${TARGET_DIR}/diagnostic_report_${TIMESTAMP}.txt"
CHECK_WARNINGS=0

run_section() {
    local title="$1"
    shift
    {
        echo "================================================================================"
        echo "SECTION: ${title}"
        echo "================================================================================"
        "$@" 2>&1
        rc=$?
        echo
    } >> "$REPORT_FILE"
    return "$rc"
}

{
    echo "LINUX SERVER & NETWORK DIAGNOSTIC REPORT"
    echo "Generated : $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "Host      : $(hostname -f 2>/dev/null || hostname)"
    echo "User      : $(id -un)"
    echo "Notice    : Contains host IPs/routes/ports. Do NOT commit to Git unreviewed."
    echo
} > "$REPORT_FILE"

run_section "System Health" "${SCRIPT_DIR}/system_health_check.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))
run_section "Disk Utilization" "${SCRIPT_DIR}/disk_monitor.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))
run_section "Memory Utilization" "${SCRIPT_DIR}/memory_monitor.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))

{
    echo "================================================================================"
    echo "SECTION: Network Interfaces & Routing"
    echo "================================================================================"
    if command -v ip >/dev/null 2>&1; then
        echo "--- ip -br addr ---"
        ip -br addr 2>&1
        echo
        echo "--- ip route ---"
        ip route 2>&1
    else
        echo "iproute2 ('ip' command) not found."
        ((CHECK_WARNINGS++))
    fi
    echo
    echo "================================================================================"
    echo "SECTION: Listening Sockets"
    echo "================================================================================"
    if command -v ss >/dev/null 2>&1; then
        ss -tulnp 2>&1 || ss -tuln 2>&1
    else
        echo "'ss' command not found."
        ((CHECK_WARNINGS++))
    fi
    echo
} >> "$REPORT_FILE"

if command -v dig >/dev/null 2>&1; then
    run_section "DNS Diagnostics" "${SCRIPT_DIR}/dns_diagnostic.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))
else
    echo "SECTION: DNS Diagnostics - skipped ('dig' not installed)" >> "$REPORT_FILE"
    ((CHECK_WARNINGS++))
fi

if command -v ping >/dev/null 2>&1 && command -v nc >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
    run_section "Network Connectivity" "${SCRIPT_DIR}/network_connectivity_check.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))
else
    echo "SECTION: Network Connectivity - skipped (missing ping/nc/curl)" >> "$REPORT_FILE"
    ((CHECK_WARNINGS++))
fi

if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    run_section "Service Status" "${SCRIPT_DIR}/service_monitor.sh" --config "$CONFIG_FILE" --no-color || ((CHECK_WARNINGS++))
else
    echo "SECTION: Service Status - skipped (systemd unavailable)" >> "$REPORT_FILE"
fi

if command -v ufw >/dev/null 2>&1; then
    run_section "Firewall Status" "${SCRIPT_DIR}/firewall_status.sh" --config "$CONFIG_FILE" --no-color || true
else
    echo "SECTION: Firewall Status - skipped ('ufw' not installed)" >> "$REPORT_FILE"
fi

echo "${C_BOLD}${C_CYAN}Diagnostic report saved to:${C_RESET} ${REPORT_FILE}"
echo "${C_YELLOW}Reminder:${C_RESET} Reports may contain sensitive IPs and hostnames. Review before sharing."

if (( CHECK_WARNINGS > 0 )); then
    echo "Completed with ${CHECK_WARNINGS} warning/failed diagnostic section(s)."
    exit 1
fi

echo "${C_GREEN}[OK]${C_RESET} All executed diagnostic sections passed."
exit 0
