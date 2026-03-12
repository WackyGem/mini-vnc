#!/usr/bin/env bash
set -euo pipefail

: "${VNC_PASSWORD:=vncpass}"
: "${VNC_GEOMETRY:=1600x900}"
: "${VNC_DEPTH:=24}"
: "${VNC_DISPLAY:=:1}"
: "${VNC_PORT:=5901}"
: "${WEB_PORT:=6080}"
: "${CDP_PORT:=9222}"
: "${CHROMIUM_CDP_PORT:=9223}"
: "${CHROMIUM_USER_DATA_DIR:=/home/app/chromium}"
: "${CHROMIUM_START_URL:=about:blank}"
: "${CHROMIUM_WINDOW_SIZE:=${VNC_GEOMETRY%x*},${VNC_GEOMETRY#*x}}"
: "${CHROMIUM_WINDOW_POSITION:=0,0}"
: "${CHROMIUM_DEVICE_SCALE_FACTOR:=1}"
: "${OMEGA_AUTO_IMPORT_SOURCE:=/home/app/omega-backup/ZeroOmega.bak}"
: "${OMEGA_AUTO_IMPORT_TARGET:=/opt/zeroomega-3.4.5/auto-import.bak}"
: "${OMEGA_AUTO_IMPORT_MODULE_TARGET:=/opt/zeroomega-3.4.5/auto-import.mjs}"

export HOME="${HOME:-/home/app}"
export DISPLAY="${VNC_DISPLAY}"

mkdir -p "$HOME/.vnc"
printf "%s\n" "$VNC_PASSWORD" | vncpasswd -f > "$HOME/.vnc/passwd"
chmod 600 "$HOME/.vnc/passwd"
mkdir -p "$CHROMIUM_USER_DATA_DIR"
rm -f "$CHROMIUM_USER_DATA_DIR"/SingletonLock
rm -f "$CHROMIUM_USER_DATA_DIR"/SingletonCookie
rm -f "$CHROMIUM_USER_DATA_DIR"/SingletonSocket

if [ -f "$OMEGA_AUTO_IMPORT_SOURCE" ]; then
  omega_auto_import_actual_source="$OMEGA_AUTO_IMPORT_SOURCE"
else
  omega_auto_import_actual_source="$(
    find /home/app/omega-backup -maxdepth 1 -type f -name '*.bak' -printf '%T@ %p\n' 2>/dev/null \
      | sort -nr \
      | head -n 1 \
      | cut -d' ' -f2-
  )"
fi

if [ -n "${omega_auto_import_actual_source:-}" ] && [ -f "$omega_auto_import_actual_source" ]; then
  cp "$omega_auto_import_actual_source" "$OMEGA_AUTO_IMPORT_TARGET"
  {
    printf 'export default '
    cat "$omega_auto_import_actual_source"
    printf '\n'
  } > "$OMEGA_AUTO_IMPORT_MODULE_TARGET"
  chmod 644 "$OMEGA_AUTO_IMPORT_TARGET"
  chmod 644 "$OMEGA_AUTO_IMPORT_MODULE_TARGET"
  echo "[zeroomega] prepared auto import file from: $omega_auto_import_actual_source"
else
  rm -f "$OMEGA_AUTO_IMPORT_TARGET"
  rm -f "$OMEGA_AUTO_IMPORT_MODULE_TARGET"
  echo "[zeroomega] auto import source not found in /home/app/omega-backup"
fi

mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/chromium.desktop" <<AEOF
[Desktop Entry]
Type=Application
Name=Chromium
Exec=chromium --no-sandbox --disable-dev-shm-usage --user-data-dir=${CHROMIUM_USER_DATA_DIR} --load-extension=/opt/zeroomega-3.4.5 --remote-debugging-address=127.0.0.1 --remote-debugging-port=${CHROMIUM_CDP_PORT} --remote-debugging-allowed-origins=* --window-size=${CHROMIUM_WINDOW_SIZE} --window-position=${CHROMIUM_WINDOW_POSITION} --force-device-scale-factor=${CHROMIUM_DEVICE_SCALE_FACTOR} --new-window ${CHROMIUM_START_URL}
X-GNOME-Autostart-enabled=true
AEOF

cat > "$HOME/.vnc/xstartup" <<'XEOF'
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS

exec dbus-launch --exit-with-session startxfce4
XEOF
chmod +x "$HOME/.vnc/xstartup"

vncserver "$VNC_DISPLAY" \
  -geometry "$VNC_GEOMETRY" \
  -depth "$VNC_DEPTH" \
  -rfbport "$VNC_PORT" \
  -SecurityTypes VncAuth \
  -PasswordFile "$HOME/.vnc/passwd" \
  -localhost yes

socat TCP-LISTEN:${CDP_PORT},fork,reuseaddr TCP:127.0.0.1:${CHROMIUM_CDP_PORT} &

exec websockify --web=/usr/share/novnc/ \
  "$WEB_PORT" "localhost:$VNC_PORT"
