# devtools

Global developer tools runnable from any project directory.

## Claude Code

Runs [Claude Code](https://claude.ai/code) in Docker.

- Auth session is read from the host (`~/.claude/sessions`, `~/.claude.json`)
- All other data (memory, history, cache) persists in a `claude-memory` Docker volume — off the host filesystem
- The host Docker socket (`/var/run/docker.sock`) is mounted in, and the image ships the Docker CLI + Compose plugin (Docker-out-of-Docker). This lets Claude build images, run compose stacks, and `docker exec` to test projects from inside the container.

> ⚠️ **Security:** mounting the Docker socket grants the container (and therefore Claude) root-equivalent control of the host. Only run this on a machine you're willing to give that access — ideally a throwaway/dev VM, not a production host.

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
