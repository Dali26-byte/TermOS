#!/usr/bin/env bash
# Starts the TermOS screen: wallpaper + taskbar + xfwm4 + respawning terminal,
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
if ! pgrep -x xfwm4 >/dev/null; then
  setsid -f bash -c '
    eval "$(dbus-launch --sh-syntax)"
    feh --no-fehbg --bg-fill /usr/local/share/termos/wallpaper.png || xsetroot -solid black
    xsetroot -cursor_name left_ptr
    # Look: dark theme, every window opens centred
    xfconf-query -c xsettings -p /Net/ThemeName -n -t string -s Adwaita-dark
    xfconf-query -c xfwm4 -p /general/theme -n -t string -s Default
    xfconf-query -c xfwm4 -p /general/placement_mode -n -t string -s center
    xfconf-query -c xfwm4 -p /general/placement_ratio -n -t int -s 100
    xfconf-query -c xfwm4 -p /general/title_alignment -n -t string -s center
    export GTK_THEME=Adwaita:dark
    xfsettingsd &
    xfwm4 --compositor=off &
    sleep 1
    tint2 -c /usr/local/share/termos/tint2rc &
    FLAG="$HOME/.cache/termos-exit"
    rm -f "$FLAG"
    while [ ! -f "$FLAG" ]; do
      xfce4-terminal --disable-server --hide-menubar --hide-toolbar --hide-scrollbar --geometry=110x32 --title="TermOS"
      sleep 1
    done
    rm -f "$FLAG"
    pkill -x tint2; pkill -x xfwm4; pkill -x xfsettingsd
  ' >"$LOG/session.log" 2>&1
fi
echo ">> TermOS screen is up on port 6080 (open vnc.html, press Connect)."
