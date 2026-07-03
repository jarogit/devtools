#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

docker build -t claude-code "$SCRIPT_DIR"

STATE_DIR="$SCRIPT_DIR/var"
mkdir -p "$STATE_DIR/claude"
touch "$STATE_DIR/claude.json"

# One-time migration from the old named volume, only if the new dir is still empty
if [ -z "$(ls -A "$STATE_DIR/claude")" ] && docker volume inspect claude-memory >/dev/null 2>&1; then
  echo "Migrating state from the claude-memory volume to $STATE_DIR/claude ..."
  docker run --rm -v claude-memory:/src -v "$STATE_DIR/claude:/dst" alpine sh -c 'cp -a /src/. /dst/'
fi

# The container now runs as $(id -u):$(id -g). State left by older root-based runs
# is root-owned and unreadable/unwritable to that user (this is the EACCES on
# settings.json). Heal it once via a throwaway ROOT container, because the host
# user itself cannot chown files owned by root without sudo.
if [ -n "$(find "$STATE_DIR/claude" ! -uid "$(id -u)" -print -quit 2>/dev/null)" ]; then
  echo "Fixing ownership of $STATE_DIR/claude for uid $(id -u):$(id -g) ..."
  docker run --rm -v "$STATE_DIR/claude:/state" claude-code \
    chown -R "$(id -u):$(id -g)" /state
fi

# Write the shell function to a dedicated file (always overwritten on reinstall)
FUNCTION_FILE="${HOME}/.local/share/claude-devtools/claude.sh"
mkdir -p "$(dirname "$FUNCTION_FILE")"
cat > "$FUNCTION_FILE" <<EOF
claude() {
  # Run the container AS the host user so files it writes land as \$(id -u):\$(id -g)
  # (not root) — no chown-after-write needed. UID/GID are resolved at call time,
  # so this works whatever the host user's ids are.
  local _grp=""
  local _dgid
  _dgid="\$(getent group docker | cut -d: -f3)"
  # docker.sock is root:docker; a non-root user needs the docker gid to reach it.
  [ -n "\$_dgid" ] && _grp="--group-add \$_dgid"
  docker run --rm -it --name claude-code \\
    --user "\$(id -u):\$(id -g)" \$_grp \\
    -e HOME=/home/claude \\
    -v "\$(pwd):/app" \\
    -w /app \\
    -v "$STATE_DIR/claude:/home/claude/.claude" \\
    -v ~/.claude/sessions:/home/claude/.claude/sessions:ro \\
    -v "$STATE_DIR/claude.json:/home/claude/.claude.json" \\
    -v /var/run/docker.sock:/var/run/docker.sock \\
    claude-code "\$@"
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
