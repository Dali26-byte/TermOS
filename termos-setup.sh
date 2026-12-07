#!/bin/bash
# =====================================================================
#  TermOS setup  (steps 3 + 4)
#  Run INSIDE a fresh Debian 13 minimal install (no desktop), never on Mint.
#  Usage:   sudo bash termos-setup.sh
#  Result:  boots to a pure black screen with one terminal window.
#           Windows can be moved, resized and minimized. Nothing else on screen.
# =====================================================================
set -euo pipefail

# ---------- safety checks ----------
if [ "$(id -u)" -ne 0 ]; then
  echo "Please run with sudo:  sudo bash $0"; exit 1
fi
U="${SUDO_USER:-}"
if [ -z "$U" ] || [ "$U" = "root" ]; then
  echo "Run this as your normal user with sudo (not logged in as root)."; exit 1
fi
if grep -qi "linuxmint" /etc/os-release; then
  echo "This looks like Linux Mint. TermOS setup is only for the Debian VM. Stopping."; exit 1
fi
if ! grep -qi "debian" /etc/os-release; then
  echo "This is not Debian. Stopping to be safe."; exit 1
fi
H="$(getent passwd "$U" | cut -d: -f6)"
echo ">> Setting up TermOS for user '$U' (home: $H)"

# ---------- 1. packages ----------
apt-get update
apt-get install -y \
  xorg xinit x11-xserver-utils \
  xfwm4 xfce4-settings xfconf xfce4-terminal \
  dbus-x11 fzf wmctrl libgtk-3-bin fonts-dejavu-core
apt-get install -y fastfetch || echo ">> fastfetch not available, skipping (optional)"

# ---------- 2. auto-login on tty1 ----------
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf <<EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin $U --noclear %I \$TERM
EOF
systemctl daemon-reload

# ---------- 3. start the graphics after login (tty1 only) ----------
cat > "$H/.bash_profile" <<'EOF'
# Load the normal profile first
[ -f "$HOME/.profile" ] && . "$HOME/.profile"

# TermOS: on tty1, start the black-void desktop.
# Not using 'exec', so if graphics ever fail you land in this text shell instead of a login loop.
if [ -z "${DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
  startx
  echo "TermOS desktop closed. Type 'startx' to open it again."
fi
EOF

# ---------- 4. the session: black void + window manager + terminal ----------
cat > "$H/.xinitrc" <<'EOF'
#!/bin/sh
# Session bus (needed by the window manager settings)
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  eval "$(dbus-launch --sh-syntax --exit-with-session)"
fi

# The black void: solid black background, normal arrow cursor, nothing else drawn
xsetroot -solid black
xsetroot -cursor_name left_ptr

# Look: dark theme, every window opens centred
xfconf-query -c xsettings -p /Net/ThemeName -n -t string -s Adwaita-dark
xfconf-query -c xfwm4 -p /general/placement_mode -n -t string -s center
xfconf-query -c xfwm4 -p /general/placement_ratio -n -t int -s 100
xfconf-query -c xfwm4 -p /general/title_alignment -n -t string -s center
export GTK_THEME=Adwaita:dark

# Settings daemon (keyboard shortcuts like Alt+Tab) and the window manager
# xfwm4 gives every window a title bar with minimize, maximize and close.
xfsettingsd &
xfwm4 --compositor=off &

# The terminal. If you close the last one, a fresh one comes back.
# 'exit-termos' creates the flag file below to leave for real.
FLAG="$HOME/.cache/termos-exit"
mkdir -p "$HOME/.cache"; rm -f "$FLAG"
while [ ! -f "$FLAG" ]; do
  xfce4-terminal --disable-server --hide-menubar --hide-toolbar --hide-scrollbar --geometry=110x32 --title="TermOS"
  sleep 1
done
rm -f "$FLAG"
EOF
chmod +x "$H/.xinitrc"

# ---------- 5. terminal commands ----------
MARK="# >>> TermOS >>>"
touch "$H/.bashrc"
if ! grep -qF "$MARK" "$H/.bashrc"; then
cat >> "$H/.bashrc" <<'EOF'

# >>> TermOS >>>
# open           -> pick an installed app from a searchable list
# open firefox   -> start that app directly
open() {
  if [ $# -gt 0 ]; then
    if command -v "$1" >/dev/null 2>&1; then
      setsid -f "$@" >/dev/null 2>&1
    else
      echo "No app called '$1'. Type 'open' on its own to see the list."
    fi
    return
  fi
  local pick
  pick=$(
    for f in /usr/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop; do
      [ -f "$f" ] || continue
      grep -q '^NoDisplay=true' "$f" && continue
      n=$(grep -m1 '^Name=' "$f" | cut -d= -f2-)
      [ -n "$n" ] && printf '%s\t%s\n' "$n" "$(basename "$f" .desktop)"
    done | sort -u | fzf --delimiter='\t' --with-nth=1 --prompt='open > ' | cut -f2
  )
  [ -n "$pick" ] && setsid -f gtk-launch "$pick" >/dev/null 2>&1
}

# win -> list every open window (minimized ones too) and bring one back
win() {
  local id
  id=$(wmctrl -l | fzf --with-nth=4.. --prompt='window > ' | awk '{print $1}')
  [ -n "$id" ] && wmctrl -ia "$id"
}

# dash -> welcome screen
dash() {
  clear
  if command -v fastfetch >/dev/null 2>&1; then
    fastfetch
  else
    echo "  TermOS"
    echo "  $(date '+%A, %d %B %Y  %H:%M')"
    echo "  up $(uptime -p | sed 's/^up //')"
    free -h | awk '/^Mem:/ {print "  RAM used " $3 " of " $2}'
  fi
  echo
  echo "  open    pick an app      win    bring back a window"
  echo "  dash    this screen      help-termos   all commands"
  echo
}

help-termos() {
  cat <<'HELP'
  open              searchable list of apps
  open <name>       start an app, e.g. open firefox
  win               show all windows, pick one to restore
  dash              welcome screen
  exit-termos       leave the desktop (back to text mode)
  sudo poweroff     shut down
  sudo reboot       restart

  Alt+Tab           switch windows (includes minimized ones)
  Alt+F9            minimize the current window
  Alt+F10           maximize / restore
  Alt+F4            close
  Ctrl+Shift+N      new terminal window
  Ctrl+Alt+F2       emergency text login (Ctrl+Alt+F1 to return)
HELP
}

exit-termos() {
  touch "$HOME/.cache/termos-exit"
  pkill -u "$USER" -x xfce4-terminal
}

# Show the welcome screen in each new terminal window
case $- in *i*) [ -n "${DISPLAY:-}" ] && dash ;; esac
# <<< TermOS <<<
EOF
fi

chown "$U:$U" "$H/.bash_profile" "$H/.xinitrc" "$H/.bashrc"

echo
echo ">> TermOS is set up. Type:  sudo reboot"
echo ">> To undo: restore the VM snapshot you took before running this."
