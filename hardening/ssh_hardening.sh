#!/usr/bin/env bash
# ssh_hardening.sh — harden sshd on Ubuntu/Debian without locking yourself out.
#
# Design choices that matter:
#   * Writes a drop-in (/etc/ssh/sshd_config.d/99-hardening.conf) instead of
#     sed-ing /etc/ssh/sshd_config. Includes are read in filename order and the
#     first match wins, so a drop-in beats cloud-init's defaults and is trivial
#     to remove with one flag.
#   * Root login stays ALLOWED-BY-KEY by default. `--no-root-login` is opt-in,
#     because a script that silently disables root login has locked operators
#     out of more servers than it has secured.
#   * --dry-run prints the file it would write and changes nothing.
#   * Validates with `sshd -t` BEFORE touching the live service, rolls back on a
#     bad config, and reloads (not restarts) so open sessions survive.
#
# Usage:
#   sudo ./ssh_hardening.sh --dry-run          # show the plan, change nothing
#   sudo ./ssh_hardening.sh                    # apply (root by key allowed)
#   sudo ./ssh_hardening.sh --no-root-login    # also forbid root entirely
#   sudo ./ssh_hardening.sh --undo             # remove the drop-in and reload
set -euo pipefail

DROPIN="/etc/ssh/sshd_config.d/99-hardening.conf"
DRY_RUN=0
ROOT_LOGIN="prohibit-password"
UNDO=0

usage() {
    sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
    exit "${1:-0}"
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --no-root-login) ROOT_LOGIN="no" ;;
        --undo) UNDO=1 ;;
        -h|--help) usage 0 ;;
        *) echo "unknown option: $1" >&2; usage 1 ;;
    esac
    shift
done

if [ "$(id -u)" -ne 0 ]; then
    echo "run as root: this writes under /etc/ssh" >&2
    exit 1
fi

reload_sshd() {
    sshd -t
    systemctl reload ssh 2>/dev/null || systemctl reload sshd
}

if [ "$UNDO" -eq 1 ]; then
    if [ -f "$DROPIN" ]; then
        rm -f "$DROPIN"
        echo "[+] removed $DROPIN"
    else
        echo "[=] $DROPIN does not exist"
    fi
    reload_sshd && echo "[+] sshd reloaded"
    exit 0
fi

CONFIG="# Written by security-toolkit/ssh_hardening.sh — remove with --undo.
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
PermitEmptyPasswords no
PermitRootLogin ${ROOT_LOGIN}
MaxAuthTries 3
LoginGraceTime 20
MaxSessions 8
ClientAliveInterval 300
ClientAliveCountMax 2
X11Forwarding no
AllowAgentForwarding no
PermitUserEnvironment no
AllowTcpForwarding yes"

echo "[*] target: $DROPIN"
echo "[*] root login policy: $ROOT_LOGIN"

if [ "$DRY_RUN" -eq 1 ]; then
    echo "----- would write -----"
    printf '%s\n' "$CONFIG"
    echo "----------------------"
    echo "[=] dry run: nothing changed"
    exit 0
fi

backup=""
if [ -f "$DROPIN" ]; then
    backup="${DROPIN}.bak.$(date +%Y%m%dT%H%M%S)"
    cp -a "$DROPIN" "$backup"
    echo "[+] previous drop-in saved: $backup"
fi

mkdir -p "$(dirname "$DROPIN")"
printf '%s\n' "$CONFIG" > "$DROPIN"

if ! sshd -t; then
    echo "[!] sshd rejected the new config; rolling back" >&2
    if [ -n "$backup" ]; then cp -a "$backup" "$DROPIN"; else rm -f "$DROPIN"; fi
    exit 1
fi

systemctl reload ssh 2>/dev/null || systemctl reload sshd
echo "[+] config valid and reloaded (existing sessions untouched)"

if ! grep -qE "^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/\*\.conf" /etc/ssh/sshd_config; then
    echo "[!] /etc/ssh/sshd_config has no Include for sshd_config.d — this drop-in may be ignored."
    echo "    Add: Include /etc/ssh/sshd_config.d/*.conf"
fi

echo "[i] prove access from a NEW terminal before closing this one:"
echo "    ssh -o PreferredAuthentications=publickey root@<host>"
