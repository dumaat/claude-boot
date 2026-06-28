#!/usr/bin/env bash
#
# claude-boot installer: seeds your config, installs a systemd *user*
# service, enables linger (so it starts at boot before you log in),
# and enables the service.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

chmod +x "$SCRIPT_DIR"/*.sh

# 1) Seed a per-user config (never overwritten by `git pull`).
CONF_DIR="$HOME/.config/claude-boot"
mkdir -p "$CONF_DIR"
if [[ ! -f "$CONF_DIR/claudes.conf" ]]; then
  cp "$SCRIPT_DIR/claudes.conf" "$CONF_DIR/claudes.conf"
  echo "Seeded config -> $CONF_DIR/claudes.conf  (edit this to choose sessions)"
else
  echo "Config already exists -> $CONF_DIR/claudes.conf  (left untouched)"
fi

# 2) Install the systemd user unit with real paths substituted in.
UNIT_DIR="$HOME/.config/systemd/user"
mkdir -p "$UNIT_DIR"
sed -e "s#@START@#$SCRIPT_DIR/start-claudes.sh#" \
    -e "s#@STOP@#$SCRIPT_DIR/stop-claudes.sh#" \
    "$SCRIPT_DIR/claude-boot.service" > "$UNIT_DIR/claude-boot.service"
echo "Installed unit -> $UNIT_DIR/claude-boot.service"

# 3) Enable linger so user services run at boot without an active login.
if command -v loginctl >/dev/null 2>&1; then
  if [[ "$(loginctl show-user "$USER" -p Linger --value 2>/dev/null)" != "yes" ]]; then
    echo "Enabling linger (needs sudo)..."
    sudo loginctl enable-linger "$USER" \
      || echo "WARN: could not enable linger; the service will only start after you log in."
  fi
fi

# 4) Enable (and reload) the service.
systemctl --user daemon-reload
systemctl --user enable claude-boot.service

cat <<EOF

Done. claude-boot is installed and will start at the next reboot.

Useful commands:
  systemctl --user start  claude-boot.service   # start now
  systemctl --user stop   claude-boot.service   # stop the sessions
  systemctl --user status claude-boot.service   # check status
  tmux ls                                        # list running sessions
  tmux attach -t main                            # watch a session (shows the QR/URL)

Edit which Claudes start (and their names) here:
  $CONF_DIR/claudes.conf
EOF
