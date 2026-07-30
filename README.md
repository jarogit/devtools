# devtools

Global developer tools runnable from any project directory.

## Claude Code

Runs [Claude Code](https://claude.ai/code) in Docker.

- Login and all state (credentials, memory, history, cache) persist in `claude/var/`
on the host, bind-mounted into the container.
- The container **runs as the host user who invokes `claude`** — its `uid:gid` is 
resolved at runtime (`id -u`/`id -g`). So files Claude writes into your project are 
owned by **you** on the host, exactly as if you'd created them yourself.
- The persisted state in `claude/var/` is owned by the user who ran `install.sh`. 
Run the installer as the same account that will run `claude` (e.g. `webadmin`) so the 
login persists across runs. Because the login now belongs to that uid, it is **not** 
shared with a *different* host user (e.g. root/console) — that user would get its own login.
- The host Docker socket (`/var/run/docker.sock`) is mounted in, and the image ships 
the Docker CLI + Compose plugin (Docker-out-of-Docker). This lets Claude build images, 
run compose stacks, and `docker exec` to test projects from inside the container.

> ⚠️ **Security:** mounting the Docker socket grants the container (and therefore Claude) 
root-equivalent control of the host. Only run this on a machine you're willing to give 
that access — ideally a throwaway/dev VM, not a production host.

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

On first run, authenticate with `/login` inside Claude Code. Every subsequent run — by 
any host user — reuses that same login.

**Update Claude Code:**

```bash
docker build --no-cache -t claude-code path/to/devtools/claude/
```
