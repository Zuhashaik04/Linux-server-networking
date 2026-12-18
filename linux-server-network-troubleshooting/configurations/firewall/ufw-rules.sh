#!/usr/bin/env bash
# ==============================================================================
# Script:       ufw-rules.sh
# Purpose:      Safely preview or apply baseline UFW firewall rules on an Ubuntu
#               lab server. Runs in DRY-RUN mode by default.
# Usage:        ./ufw-rules.sh [OPTIONS]
# Options:
#   --apply                 Actually execute UFW commands (requires root/sudo)
#   --ssh-port <port>       SSH port to allow before enabling UFW (default: 22)
#   --allow-web             Also allow HTTP (80/tcp) and HTTPS (443/tcp)
#   --deny-port <port/proto> Example rule to deny a specific port (e.g. 23/tcp)
#   -h, --help              Show this help message and exit
# Exit Codes:
#   0  Success (dry-run printed or rules applied)
#   1  Safety refusal or execution failure (e.g. missing SSH rule or not root)
#   2  Invalid CLI usage or argument
#   3  Missing required dependency (ufw)
# Notes:
#   - Never uses `ufw --force reset`.
#   - Refuses to enable UFW unless a valid SSH allow rule is included.
# ==============================================================================

set -uo pipefail

APPLY_MODE=false
SSH_PORT=22
ALLOW_WEB=false
DENY_PORT=""

usage() {
    sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
}

is_valid_port() {
    local p="$1"
    [[ "$p" =~ ^[0-9]+$ ]] && (( p >= 1 && p <= 65535 ))
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --apply)
            APPLY_MODE=true
            shift
            ;;
        --ssh-port)
            if [[ -z "${2:-}" ]]; then
                echo "Error: --ssh-port requires a port number." >&2
                exit 2
            fi
            SSH_PORT="$2"
            shift 2
            ;;
        --allow-web)
            ALLOW_WEB=true
            shift
            ;;
        --deny-port)
            if [[ -z "${2:-}" ]]; then
                echo "Error: --deny-port requires a value such as 23/tcp." >&2
                exit 2
            fi
            DENY_PORT="$2"
            shift 2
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

if ! is_valid_port "$SSH_PORT"; then
    echo "Error: Invalid SSH port '$SSH_PORT'. Must be 1-65535." >&2
    exit 2
fi

if [[ -n "$DENY_PORT" ]] && ! [[ "$DENY_PORT" =~ ^[0-9]+(/(tcp|udp))?$ ]]; then
    echo "Error: Invalid --deny-port format '$DENY_PORT'. Expected <port> or <port>/tcp|udp." >&2
    exit 2
fi

# Build ordered list of UFW commands
COMMANDS=(
    "ufw default deny incoming"
    "ufw default allow outgoing"
    "ufw allow ${SSH_PORT}/tcp comment 'Allow SSH'"
)

if [[ "$ALLOW_WEB" == true ]]; then
    COMMANDS+=(
        "ufw allow 80/tcp comment 'Allow HTTP'"
        "ufw allow 443/tcp comment 'Allow HTTPS'"
    )
fi

if [[ -n "$DENY_PORT" ]]; then
    COMMANDS+=("ufw deny ${DENY_PORT} comment 'Explicit lab deny rule'")
fi

# Safety verification: confirm an SSH allow rule is present before `ufw enable`
HAS_SSH_RULE=false
for cmd in "${COMMANDS[@]}"; do
    if [[ "$cmd" == "ufw allow ${SSH_PORT}/tcp"* ]]; then
        HAS_SSH_RULE=true
        break
    fi
done

if [[ "$HAS_SSH_RULE" != true ]]; then
    echo "SAFETY ABORT: Refusing to enable UFW without an explicit SSH allow rule." >&2
    exit 1
fi

COMMANDS+=("ufw --force enable" "ufw status verbose")

if [[ "$APPLY_MODE" != true ]]; then
    echo "[DRY-RUN] No changes applied. Re-run with sudo and --apply to execute:"
    echo
    for cmd in "${COMMANDS[@]}"; do
        echo "  sudo $cmd"
    done
    echo
    echo "Tip: Keep an active SSH session open and test a new SSH connection after applying."
    exit 0
fi

# Execution mode checks
if ! command -v ufw >/dev/null 2>&1; then
    echo "Error: 'ufw' is not installed. Install with: sudo apt update && sudo apt install -y ufw" >&2
    exit 3
fi

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "Error: --apply requires root privileges. Run with: sudo $0 --apply" >&2
    exit 1
fi

echo "Applying UFW baseline rules (SSH port ${SSH_PORT}/tcp allowed first)..."
for cmd in "${COMMANDS[@]}"; do
    echo "+ $cmd"
    # shellcheck disable=SC2086
    if ! eval "$cmd"; then
        echo "Error: Command failed: $cmd" >&2
        exit 1
    fi
done

echo "UFW baseline applied successfully."
exit 0
