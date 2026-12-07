#!/usr/bin/env bash
# TermOS in a Codespace: installs the same pieces as the home VM,
# plus a VNC screen you open in the browser.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  tigervnc-standalone-server novnc websockify \
  x11-xserver-utils matchbox-window-manager xfce4-terminal \
  dbus-x11 fzf wmctrl libgtk-3-bin fonts-dejavu-core fonts-jetbrains-mono procps \
  firefox-esr mousepad thunar ristretto mpv htop \
  tmux neofetch libcurses-perl tty-clock cmatrix cbonsai libaa-bin curl ca-certificates

# pipes.sh (not packaged in Debian 12)
sudo curl -fsSL -o /usr/local/bin/pipes.sh \
  https://raw.githubusercontent.com/pipeseroni/pipes.sh/v1.3.0/pipes.sh \
  && sudo chmod 755 /usr/local/bin/pipes.sh \
  || echo ">> pipes.sh download failed; that pane will stay empty"

# Terminal commands: open, win, dash, help-termos, exit-termos
touch "$HOME/.bashrc"
# Replace any older TermOS block so updates take effect
sed -i '/^# >>> TermOS >>>$/,/^# <<< TermOS <<<$/d' "$HOME/.bashrc"
cat "$DIR/termos-bashrc.sh" >> "$HOME/.bashrc"

# asciiquarium (not packaged in Debian 12): the script plus its free
# Term::Animation Perl module, both copied into /usr/local
TMP=$(mktemp -d)
if curl -fsSL -o "$TMP/ta.tgz" https://cpan.metacpan.org/authors/id/K/KB/KBAUCOM/Term-Animation-2.6.tar.gz \
   && curl -fsSL -o "$TMP/asciiquarium" https://raw.githubusercontent.com/cmatsuoka/asciiquarium/master/asciiquarium; then
  tar xzf "$TMP/ta.tgz" -C "$TMP"
  sudo install -d /usr/local/lib/site_perl
  sudo cp -r "$TMP/Term-Animation-2.6/lib/Term" /usr/local/lib/site_perl/
  sudo chmod -R a+rX /usr/local/lib/site_perl
  sudo install -m 755 "$TMP/asciiquarium" /usr/local/bin/asciiquarium
else
  echo ">> asciiquarium download failed; that pane will stay empty"
fi
rm -rf "$TMP"

# The TermOS screen: tmux grid, neofetch logo, keys
sudo install -d /usr/local/share/termos
sudo install -m 755 "$DIR/screen/termos-screen" "$DIR/screen/termos-session" "$DIR/screen/termos-lock" /usr/local/bin/
sudo rm -f /usr/local/bin/termos-cow
for f in tmux.conf neofetch.conf termos-logo.txt kbdconfig; do
  sudo install -m 644 "$DIR/screen/$f" "/usr/local/share/termos/$f"
done
sudo rm -f /usr/local/share/termos/wallpaper.png /usr/local/share/termos/tint2rc \
  /usr/local/share/termos/termos-terminal.png /usr/local/share/applications/termos-terminal.desktop

# Terminal look: JetBrains Mono, green-on-black, block cursor
mkdir -p "$HOME/.config/xfce4/terminal"
cp "$DIR/termos-terminalrc" "$HOME/.config/xfce4/terminal/terminalrc"

# termos-start: (re)open the desktop from the Codespace terminal
sudo install -m 755 "$DIR/termos-start.sh" /usr/local/bin/termos-start
if pgrep -x Xvnc >/dev/null; then
  echo ">> TermOS is running: type  source ~/.bashrc && restart-termos  to load the new screen."
fi
echo ">> TermOS installed. Open the 'TermOS screen' port (6080) and pick vnc.html."
