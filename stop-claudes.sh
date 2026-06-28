#!/usr/bin/env bash
#
# claude-boot: stop the tmux sessions named in the config file.
# (Used as the systemd ExecStop; also handy to run by hand.)
#
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CONFIG="${CLAUDE_BOOT_CONFIG:-}"
if [[ -z "$CONFIG" ]]; then
  if [[ -f "$HOME/.config/claude-boot/claudes.conf" ]]; then
    CONFIG="$HOME/.config/claude-boot/claudes.conf"
  else
    CONFIG="$SCRIPT_DIR/claudes.conf"
  fi
fi

[[ -f "$CONFIG" ]] || { echo "claude-boot: config not found at $CONFIG" >&2; exit 0; }

while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%%#*}"
  read -r name _ <<<"$line"
  [[ -z "${name:-}" ]] && continue

  if tmux has-session -t "=$name" 2>/dev/null; then
    tmux kill-session -t "=$name"
    echo "claude-boot: stopped session '$name'"
  fi
done < "$CONFIG"
