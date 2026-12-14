#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

docker build --build-arg CLAUDE_CODE_REFRESH="$(date +%s)" -t claude-code "$SCRIPT_DIR"

STATE_DIR="$SCRIPT_DIR/var"
CHROME_PROFILE="$(cd "$SCRIPT_DIR/.." && pwd)/chrome/var/home/profile"
mkdir -p "$STATE_DIR/claude" "$STATE_DIR/chrome-bridge"
touch "$STATE_DIR/claude.json"
# Claude Code refuses a bridge socket dir that is not 0700 and owned by the caller
chmod 700 "$STATE_DIR/chrome-bridge"

# The container runs as the host user who INSTALLS and RUNS `claude`.
# Files Claude writes into the mounted project are therefore owned by you on the host,
# exactly as if you'd created them yourself.
if [ "$(id -u)" -eq 0 ]; then
  echo "WARNING: running install.sh as root — the state will be owned by root," >&2
  echo "         and \`claude\` run by a normal user won't be able to write it." >&2
  echo "         Run install.sh as the user who will run \`claude\`." >&2
fi
CLAUDE_UID="$(id -u)"
CLAUDE_GID="$(id -g)"

# One-time migration from the old named volume, only if the new dir is still empty
if [ -z "$(ls -A "$STATE_DIR/claude")" ] \
    && docker volume inspect claude-memory >/dev/null 2>&1; then
  echo "Migrating state from the claude-memory volume to $STATE_DIR/claude ..."
  docker run --rm -v claude-memory:/src -v "$STATE_DIR/claude:/dst" alpine \
    sh -c 'cp -a /src/. /dst/'
fi

# The container runs as $CLAUDE_UID:$CLAUDE_GID (the invoking user). State left by
# earlier runs under a different uid (a previous fixed 1000, an old account, a
# root run, ...) is owned by the wrong user and unreadable/unwritable to the
# caller — Claude would then be forced to /login again and couldn't persist
# config. Re-own it to match the current caller via a throwaway ROOT container,
# because a non-root host user cannot chown files it doesn't own.
if [ -n "$(find "$STATE_DIR/claude" ! -uid "$CLAUDE_UID" -print -quit 2>/dev/null)" ]
then
  echo "Fixing ownership of $STATE_DIR/claude for uid $CLAUDE_UID:$CLAUDE_GID ..."
  docker run --rm --user 0:0 -v "$STATE_DIR/claude:/state" claude-code \
    chown -R "$CLAUDE_UID:$CLAUDE_GID" /state
  docker run --rm --user 0:0 -v "$STATE_DIR/claude.json:/claude.json" claude-code \
    chown "$CLAUDE_UID:$CLAUDE_GID" /claude.json
fi

# Write the shell function to a dedicated file (always overwritten on reinstall)
FUNCTION_FILE="${HOME}/.local/share/claude-devtools/claude.sh"
mkdir -p "$(dirname "$FUNCTION_FILE")"
cat > "$FUNCTION_FILE" <<EOF
claude() {
  # Run the container as the host user who invokes \`claude\`, resolved at RUNTIME
  # (never hardcoded). Files Claude writes into your project are therefore owned
  # by you on the host — no root-owned droppings, no chown dance. If your uid:gid
  # ever changes, this picks up the new value automatically; only the persisted
  # state (\$STATE_DIR) needs a reinstall to be re-owned.
  local _uid _gid
  _uid="\$(id -u)"
  _gid="\$(id -g)"
  local _grp=""
  local _dgid
  _dgid="\$(getent group docker | cut -d: -f3)"
  # docker.sock is root:docker; a non-root user needs the docker gid to reach it.
  [ -n "\$_dgid" ] && _grp="--group-add \$_dgid"
  # the CLI finds the Chrome extension in ~/.config/google-chrome: the chrome container's profile
  local _chrome=""
  [ -d "$CHROME_PROFILE" ] && _chrome="-v $CHROME_PROFILE:/home/claude/.config/google-chrome:ro"
  # the bridge sockets are named after the native host's pid: both containers share the host pids
  # "claude" explicitly: the node image entrypoint runs options like --chrome as node options
  docker run --rm -it --name claude-code \\
    --pid=host \\
    --user "\$_uid:\$_gid" \$_grp \$_chrome \\
    -e HOME=/home/claude \\
    -e TZ=Europe/Prague \\
    -v "\$(pwd):/app" \\
    -w /app \\
    -v "$STATE_DIR/claude:/home/claude/.claude" \\
    -v ~/.claude/sessions:/home/claude/.claude/sessions:ro \\
    -v "$STATE_DIR/claude.json:/home/claude/.claude.json" \\
    -v /var/run/docker.sock:/var/run/docker.sock \\
    -v "$STATE_DIR/chrome-bridge:/tmp/claude-mcp-browser-bridge-node" \\
    -v "$STATE_DIR/chrome-bridge:/tmp/claude-mcp-browser-bridge-default" \\
    claude-code claude "\$@"
}
EOF

# Add source line to shell rc once
SHELL_RC="${HOME}/.bashrc"
[[ "$SHELL" == */zsh ]] && SHELL_RC="${HOME}/.zshrc"

if ! grep -q 'claude-devtools' "$SHELL_RC"; then
  echo "" >> "$SHELL_RC"
  echo "source \"$FUNCTION_FILE\"" >> "$SHELL_RC"
  echo "Added claude() to $SHELL_RC — reload your shell before use: source ~/.bashrc"
else
  echo "claude() updated — reload your shell before use: source ~/.bashrc"
fi

echo ""
echo "Run Claude from any project directory:"
echo ""
echo "  cd ~/your-project"
echo "  claude"
