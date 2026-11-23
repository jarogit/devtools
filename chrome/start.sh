#!/usr/bin/env bash
set -euo pipefail

export DISPLAY=:1
GEOMETRY="${SCREEN_GEOMETRY:-1600x1000x24}"

if [ -z "${VNC_PASSWORD:-}" ]; then
    echo "VNC_PASSWORD is not set" >&2
    exit 1
fi

mkdir -p "$HOME/.vnc" "$HOME/profile"
x11vnc -storepasswd "$VNC_PASSWORD" "$HOME/.vnc/passwd" >/dev/null 2>&1
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1

Xvfb :1 -screen 0 "$GEOMETRY" -nolisten tcp >/dev/null 2>&1 &
for _ in $(seq 100); do [ -e /tmp/.X11-unix/X1 ] && break; sleep 0.1; done

fluxbox >/dev/null 2>&1 &
x11vnc -display :1 -rfbauth "$HOME/.vnc/passwd" -rfbport 5900 \
    -localhost -forever -shared -quiet >/dev/null 2>&1 &
websockify --web /usr/share/novnc 6080 localhost:5900 >/dev/null 2>&1 &

# Pin dev self-signed certs by key instead of disabling TLS checks globally
# (they lack SANs, so trusting them is not enough).
spki=()
for cert in /certs/*.crt /certs/*.pem; do
    [ -f "$cert" ] || continue
    spki+=("$(openssl x509 -in "$cert" -pubkey -noout \
        | openssl pkey -pubin -outform der \
        | openssl dgst -sha256 -binary | base64)")
done
flags=()
if [ "${#spki[@]}" -gt 0 ]; then
    flags+=("--ignore-certificate-errors-spki-list=$(IFS=,; echo "${spki[*]}")")
fi

while true; do
    google-chrome \
        --no-sandbox \
        --no-first-run \
        --no-default-browser-check \
        --disable-dev-shm-usage \
        --start-maximized \
        --user-data-dir="$HOME/profile" \
        "${flags[@]}" \
        "${START_URL:-https://claude.ai/chrome}" >/dev/null 2>&1 || true
    sleep 2
done
