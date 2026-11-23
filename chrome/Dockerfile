# Built FROM claude-code so the native messaging host is the very same Claude
# Code build as the CLI session.
FROM claude-code

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        xvfb x11vnc fluxbox hsetroot novnc websockify openssl procps \
        fonts-dejavu-core fonts-noto-core fonts-noto-color-emoji \
    && curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
        | gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg \
    && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg]" \
        "https://dl.google.com/linux/chrome/deb/ stable main" \
        > /etc/apt/sources.list.d/google-chrome.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y google-chrome-stable \
    && rm -rf /var/lib/apt/lists/* \
    && install -d -m 1777 /tmp/.X11-unix

COPY native-host.sh /usr/local/bin/claude-chrome-native-host
COPY native-host.json \
    /etc/opt/chrome/native-messaging-hosts/com.anthropic.claude_code_browser_extension.json
COPY start.sh /usr/local/bin/chrome-desktop
RUN chmod 755 /usr/local/bin/claude-chrome-native-host /usr/local/bin/chrome-desktop

EXPOSE 6080
ENTRYPOINT ["/usr/local/bin/chrome-desktop"]
