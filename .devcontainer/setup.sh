#!/usr/bin/env bash
# TermOS in a Codespace: installs the same pieces as the home VM,
# plus a VNC screen you open in the browser.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  tigervnc-standalone-server novnc websockify \
  x11-xserver-utils xfwm4 xfce4-settings xfconf xfce4-terminal \
  dbus-x11 fzf wmctrl libgtk-3-bin fonts-dejavu-core procps
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y fastfetch 2>/dev/null \
  || echo ">> fastfetch not available, the plain dash will be used"

# Terminal commands: open, win, dash, help-termos, exit-termos
MARK="# >>> TermOS >>>"
touch "$HOME/.bashrc"
if ! grep -qF "$MARK" "$HOME/.bashrc"; then
  cat "$DIR/termos-bashrc.sh" >> "$HOME/.bashrc"
fi

# termos-start: (re)open the desktop from the Codespace terminal
sudo install -m 755 "$DIR/termos-start.sh" /usr/local/bin/termos-start
echo ">> TermOS installed. Open the 'TermOS screen' port (6080) and pick vnc.html."
