# claude-boot

Start one or more **Claude Code `remote-control`** sessions inside **tmux**
automatically on every reboot. How many sessions start, and their names, is
controlled by a simple config file.

Each session runs `claude remote-control` (headless, no TUI) so you can drive
it from the Claude mobile app or claude.ai/code. A small restart loop brings a
session back if it ever exits.

## Requirements

- Linux with `systemd`
- `tmux`
- `claude` ≥ 2.1.51 with an active Claude subscription (remote control needs a
  subscription, not an API key)

## Install

```bash
git clone https://github.com/dumaat/claude-boot.git ~/claude-boot
cd ~/claude-boot
./install.sh
```

This seeds your config, installs a systemd **user** service, enables linger
(so it runs at boot before you log in), and enables the service.

Start it right now without rebooting:

```bash
systemctl --user start claude-boot.service
tmux attach -t main        # shows the remote-control URL / QR code
```

## Configure

Edit `~/.config/claude-boot/claudes.conf`. One line per session:

```
# SESSION_NAME   [WORKING_DIR]   (dir defaults to $HOME, supports ~)
main    ~
work    ~/projects/work
```

Add a line to start another Claude; remove one to stop it from starting.
Re-run `systemctl --user restart claude-boot.service` to apply.

> **Workspace trust:** each working directory must be trusted by Claude Code
> first. Run `claude` in it once and accept the trust dialog, or the session
> fails to start with "Workspace not trusted". (Spawn mode is pinned to
> `same-dir` automatically, so that prompt won't block boot.)

## Commands

```bash
systemctl --user status claude-boot.service   # status
systemctl --user restart claude-boot.service  # apply config changes
tmux ls                                        # list sessions
tmux attach -t <name>                          # watch a session
./stop-claudes.sh                              # stop all configured sessions
```

## How it works

- `start-claudes.sh` reads the config and creates a detached tmux session per
  entry, each running `claude remote-control --name <name>` in a
  `while true; do …; done` restart loop.
- `claude-boot.service` is a `oneshot` systemd user unit that runs the start
  script at boot (`ExecStop` runs `stop-claudes.sh`).
- `install.sh` wires absolute paths into the unit and enables linger.

## License

MIT
