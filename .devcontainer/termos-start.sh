#!/usr/bin/env bash
# Starts the TermOS screen: full-screen tmux grid (termos-session),
# shown in the browser through noVNC on port 6080.
set -u
export DISPLAY=:1
export TZ=Asia/Kolkata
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

# 3. The session itself (the same termos-session the ISO runs)
if ! pgrep -f "termos-session" >/dev/null && ! pgrep -f "termos-session-loop" >/dev/null; then
  pkill -x tint2; pkill -x xfwm4; pkill -x xfsettingsd
  setsid -f termos-session >"$LOG/session.log" 2>&1
fi
echo ">> TermOS screen is up on port 6080 (open vnc.html, press Connect)."
