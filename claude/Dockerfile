FROM node:22-slim

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y \
    git \
    subversion \
    python3 \
    make \
    g++ \
    ca-certificates \
    curl \
    gnupg \
    tzdata

# Docker CLI + Compose plugin (client only, no daemon).
# Docker-out-of-Docker: talks to the HOST daemon via the socket mounted at runtime.
RUN install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
       > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y docker-ce-cli docker-compose-plugin

# PHP 8.5 CLI via sury/php repository
RUN curl -sSLo /etc/apt/keyrings/sury-php.gpg https://packages.sury.org/php/apt.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/sury-php.gpg] https://packages.sury.org/php/ bookworm main" \
       > /etc/apt/sources.list.d/sury-php.list \
    && apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y php8.5-cli \
    && ln -s /usr/bin/php8.5 /usr/local/bin/php85

RUN rm -rf /var/lib/apt/lists/*

# Install Claude Code globally. install.sh passes a fresh value for this arg on
# every build, so only this layer (and those below) is rebuilt to pull the latest.
ARG CLAUDE_CODE_REFRESH=
RUN npm install -g @anthropic-ai/claude-code

# The CLI is installed into the (root-owned) global npm prefix and baked into the
# image, while the container runs as a non-root host user from an ephemeral
# `--rm` container. In-place auto-update therefore both fails (no write perms)
# and would be discarded on exit. Updates come from rebuilding the image
# (install.sh -> docker build -> npm install -g pulls the latest), so disable it.
ENV DISABLE_AUTOUPDATER=1

# The container is launched with `--user <host-uid>:<host-gid>` (see install.sh)
# so files it writes are owned by the host user. That UID usually has no passwd
# entry, so give it a fixed, world-writable HOME for config/caches/backups.
ENV HOME=/home/claude
RUN install -d -m 0777 /home/claude

WORKDIR /app

CMD ["claude"]
