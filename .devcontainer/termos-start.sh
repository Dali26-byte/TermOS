#!/usr/bin/env bash
# Starts the TermOS screen: black void + xfwm4 + respawning terminal,
# shown in the browser through noVNC on port 6080.
set -u
export DISPLAY=:1
LOG="$HOME/.cache/termos"
mkdir -p "$LOG"

# 1. The virtual screen (only reachable inside the Codespace)
if ! pgrep -x Xvnc >/dev/null; then
  setsid -f Xvnc :1 -geometry 1600x900 -depth 24 \
    -SecurityTypes None -localhost >"$LOG/xvnc.log" 2>&1
  sleep 2
fi

# 2. The browser bridge on port 6080
if ! pgrep -f "websockify.*6080" >/dev/null; then
  setsid -f websockify --web /usr/share/novnc 6080 localhost:5901 \
    >"$LOG/novnc.log" 2>&1
fi

# 3. The session itself (same as the home VM's .xinitrc)
if ! pgrep -x xfwm4 >/dev/null; then
  setsid -f bash -c '
    eval "$(dbus-launch --sh-syntax)"
    xsetroot -solid black
    xsetroot -cursor_name left_ptr
    xfsettingsd &
    xfwm4 --compositor=off &
    FLAG="$HOME/.cache/termos-exit"
    rm -f "$FLAG"
    while [ ! -f "$FLAG" ]; do
      xfce4-terminal --disable-server --geometry=110x32 --title="TermOS"
      sleep 1
    done
    rm -f "$FLAG"
    pkill -x xfwm4; pkill -x xfsettingsd
  ' >"$LOG/session.log" 2>&1
fi
echo ">> TermOS screen is up on port 6080 (open vnc.html, press Connect)."
