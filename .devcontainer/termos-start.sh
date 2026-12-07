#!/usr/bin/env bash
# Starts the TermOS screen: full-screen tmux grid + xfwm4 + respawning terminal,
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

# 3. The session itself (same as the home VM's .xinitrc)
#    matchbox makes every window full screen with no title bar, so there is
#    nothing to minimize, move or resize. The first window is the TermOS screen.
if ! pgrep -f "termos-session-loop" >/dev/null; then
  setsid -f bash -c '
    : termos-session-loop
    eval "$(dbus-launch --sh-syntax)"
    xsetroot -solid black -cursor_name left_ptr
    export GTK_THEME=Adwaita:dark
    pkill -x tint2; pkill -x xfwm4; pkill -x xfsettingsd
    matchbox-window-manager -use_titlebar no -use_cursor yes \
      -kbdconfig /usr/local/share/termos/kbdconfig &
    sleep 1
    FLAG="$HOME/.cache/termos-exit"
    rm -f "$FLAG"
    while [ ! -f "$FLAG" ]; do
      xfce4-terminal --disable-server --hide-menubar --hide-toolbar --hide-scrollbar \
        --hide-borders --fullscreen --title="TermOS" -x termos-screen
      sleep 1
    done
    rm -f "$FLAG"
    tmux -L termos kill-server 2>/dev/null
    pkill -x matchbox-window-manager
  ' >"$LOG/session.log" 2>&1
fi
echo ">> TermOS screen is up on port 6080 (open vnc.html, press Connect)."
