#!/usr/bin/env bash
# TermOS in a Codespace: installs the same pieces as the home VM,
# plus a VNC screen you open in the browser.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  tigervnc-standalone-server novnc websockify \
  x11-xserver-utils xfwm4 xfce4-settings xfconf xfce4-terminal \
  dbus-x11 fzf wmctrl libgtk-3-bin fonts-dejavu-core procps \
  tint2 feh fonts-jetbrains-mono
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y fastfetch 2>/dev/null \
  || echo ">> fastfetch not available, the plain dash will be used"

# Terminal commands: open, win, dash, help-termos, exit-termos
MARK="# >>> TermOS >>>"
touch "$HOME/.bashrc"
# Replace any older TermOS block so updates take effect
sed -i '/^# >>> TermOS >>>$/,/^# <<< TermOS <<<$/d' "$HOME/.bashrc"
cat "$DIR/termos-bashrc.sh" >> "$HOME/.bashrc"

# Look: wallpaper, taskbar config, terminal icon
sudo install -d /usr/local/share/termos /usr/local/share/applications
sudo install -m 644 "$DIR/termos-wallpaper.png" /usr/local/share/termos/wallpaper.png
sudo install -m 644 "$DIR/termos-terminal.png" /usr/local/share/termos/termos-terminal.png
sudo install -m 644 "$DIR/termos-tint2rc" /usr/local/share/termos/tint2rc
sudo install -m 644 "$DIR/termos-terminal.desktop" /usr/local/share/applications/termos-terminal.desktop

# Terminal look: JetBrains Mono, green-on-black, block cursor
mkdir -p "$HOME/.config/xfce4/terminal"
cp "$DIR/termos-terminalrc" "$HOME/.config/xfce4/terminal/terminalrc"

# termos-start: (re)open the desktop from the Codespace terminal
sudo install -m 755 "$DIR/termos-start.sh" /usr/local/bin/termos-start
# If the TermOS screen is already running, apply the new look right away
if pgrep -x Xvnc >/dev/null; then
  DISPLAY=:1 feh --no-fehbg --bg-fill /usr/local/share/termos/wallpaper.png || true
  pkill -x tint2 || true
  DISPLAY=:1 setsid -f tint2 -c /usr/local/share/termos/tint2rc >/dev/null 2>&1 || true
fi
echo ">> TermOS installed. Open the 'TermOS screen' port (6080) and pick vnc.html."
