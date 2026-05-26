# devtools

Global developer tools runnable from any project directory.

## Claude Code

Runs [Claude Code](https://claude.ai/code) in Docker.

- Auth session is read from the host (`~/.claude/sessions`, `~/.claude.json`)
- All other data (memory, history, cache) persists in a `claude-memory` Docker volume — off the host filesystem

**Install:**

```bash
cd claude
chmod +x install.sh
./install.sh
source ~/.bashrc  # or ~/.zshrc
```

**Usage:**

```bash
cd ~/any-project
claude
```

On first run, authenticate with `/login` inside Claude Code. Subsequent runs reuse the session from the host.

**Update Claude Code:**

```bash
docker build --no-cache -t claude-code path/to/devtools/claude/
```
