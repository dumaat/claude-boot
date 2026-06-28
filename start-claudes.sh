#!/usr/bin/env bash
#
# claude-boot: start one tmux session per entry in the config file,
# each running `claude remote-control` with an auto-restart loop so a
# crashed or exited session comes back on its own.
#
# Config resolution order:
#   1. $CLAUDE_BOOT_CONFIG (if set)
#   2. ~/.config/claude-boot/claudes.conf
#   3. claudes.conf next to this script
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CONFIG="${CLAUDE_BOOT_CONFIG:-}"
if [[ -z "$CONFIG" ]]; then
  if [[ -f "$HOME/.config/claude-boot/claudes.conf" ]]; then
    CONFIG="$HOME/.config/claude-boot/claudes.conf"
  else
    CONFIG="$SCRIPT_DIR/claudes.conf"
  fi
fi

CLAUDE_BIN="${CLAUDE_BIN:-$(command -v claude || true)}"
[[ -z "$CLAUDE_BIN" && -x "$HOME/.local/bin/claude" ]] && CLAUDE_BIN="$HOME/.local/bin/claude"

if ! command -v tmux >/dev/null 2>&1; then
  echo "claude-boot: tmux is not installed" >&2; exit 1
fi
if [[ -z "$CLAUDE_BIN" ]]; then
  echo "claude-boot: 'claude' binary not found (set CLAUDE_BIN)" >&2; exit 1
fi
if [[ ! -f "$CONFIG" ]]; then
  echo "claude-boot: config not found at $CONFIG" >&2; exit 1
fi

echo "claude-boot: using config $CONFIG"
launched=0

while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%%#*}"                       # strip comments
  read -r name dir _ <<<"$line"            # split into fields
  [[ -z "${name:-}" ]] && continue         # skip blank lines

  dir="${dir:-$HOME}"
  dir="${dir/#\~/$HOME}"                    # expand leading ~

  if tmux has-session -t "=$name" 2>/dev/null; then
    echo "claude-boot: session '$name' already running, skipping"
    continue
  fi

  mkdir -p "$dir" 2>/dev/null || true
  tmux new-session -d -s "$name" -c "$dir" \
    "while true; do '$CLAUDE_BIN' remote-control --name '$name' --spawn=same-dir; \
     echo '[claude-boot] claude exited (code '\$?'), restarting in 5s...'; sleep 5; done"

  echo "claude-boot: started session '$name' in '$dir'"
  launched=$((launched + 1))
done < "$CONFIG"

echo "claude-boot: launched $launched session(s)"
