#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Build the image
docker build -t claude-code "$SCRIPT_DIR"

# Write the shell function to a dedicated file (always overwritten on reinstall)
FUNCTION_FILE="${HOME}/.local/share/claude-devtools/claude.sh"
mkdir -p "$(dirname "$FUNCTION_FILE")"
cat > "$FUNCTION_FILE" <<'EOF'
claude() {
  docker run --rm -it --name claude-code \
    -v "$(pwd):/app" \
    -w /app \
    -v claude-memory:/root/.claude \
    -v ~/.claude/sessions:/root/.claude/sessions:ro \
    -v ~/.claude.json:/root/.claude.json \
    -v /var/run/docker.sock:/var/run/docker.sock \
    claude-code "$@"
}
EOF

# Add source line to shell rc once
SHELL_RC="${HOME}/.bashrc"
[[ "$SHELL" == */zsh ]] && SHELL_RC="${HOME}/.zshrc"

SOURCE_LINE="source \"$FUNCTION_FILE\""
if ! grep -q 'claude-devtools' "$SHELL_RC"; then
  echo "" >> "$SHELL_RC"
  echo "$SOURCE_LINE" >> "$SHELL_RC"
  echo "Added claude() to $SHELL_RC — reload your shell before use."
else
  echo "claude() updated — reload your shell before use."
fi

echo ""
echo "Run Claude from any project directory:"
echo ""
echo "  cd ~/your-project"
echo "  claude"
