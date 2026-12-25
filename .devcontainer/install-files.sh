#!/usr/bin/env bash
# Installs the TermOS screen, commands and pictures.
#   install-files.sh              into this system (/usr/local) + your ~/.bashrc
#   install-files.sh --root DIR   into an ISO tree at DIR (used by iso/build.sh)
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
S="$DIR/screen"
ROOT=""; SUDO="sudo"
if [ "${1:-}" = --root ]; then ROOT=$2; SUDO=""; fi
[ "$(id -u)" = 0 ] && SUDO=""
BIN="$ROOT/usr/local/bin"; SHARE="$ROOT/usr/local/share/termos"
$SUDO install -d "$BIN" "$SHARE"
for f in "$S"/termos-*; do [[ $f == *.txt ]] || $SUDO install -m 755 "$f" "$BIN/"; done
$SUDO install -m 644 "$S/tmux.conf" "$S/openbox-rc.xml" "$S/openbox-menu.xml" "$S/neofetch.conf" "$S/termos-logo.txt" "$S"/art/*.png "$SHARE/"
$SUDO install -m 644 "$S/termos-store-apps.txt" "$SHARE/store-apps.txt"
$SUDO install -d "$SHARE/sounds" "$SHARE/layouts" "$SHARE/panes" "$SHARE/ranger/colorschemes"
$SUDO install -m 644 "$S/ranger/rc.conf" "$SHARE/ranger/"
$SUDO install -m 644 "$S/ranger/colorschemes/termos.py" "$SHARE/ranger/colorschemes/"
$SUDO install -m 644 "$S"/sounds/*.wav "$SHARE/sounds/"
$SUDO install -m 644 "$S"/layouts/*.json "$SHARE/layouts/"
$SUDO install -m 755 "$S"/panes/* "$SHARE/panes/"
$SUDO install -d "$ROOT/usr/local/share/themes/TermOS/openbox-3"
$SUDO install -m 644 "$S/openbox-theme/themerc" "$S/openbox-theme/shade.xbm" "$S/openbox-theme/shade_toggled.xbm" "$ROOT/usr/local/share/themes/TermOS/openbox-3/"
$SUDO install -m 644 "$DIR/termos-bashrc.sh" "$SHARE/bashrc-block"
$SUDO install -m 644 "$DIR/VERSION" "$SHARE/VERSION"
$SUDO install -m 644 "$DIR/termos-terminalrc" "$SHARE/terminalrc"
$SUDO rm -f "$BIN/termos-cow"
[ -n "$ROOT" ] && exit 0

# Your shell: replace the TermOS block in ~/.bashrc so updates take effect
touch "$HOME/.bashrc"
sed -i '/^# >>> TermOS >>>$/,/^# <<< TermOS <<<$/d' "$HOME/.bashrc"
cat "$DIR/termos-bashrc.sh" >> "$HOME/.bashrc"
# Terminal look, only the first time (theme and wallpaper edit it later)
mkdir -p "$HOME/.config/xfce4/terminal"
[ -f "$HOME/.config/xfce4/terminal/terminalrc" ] || cp "$DIR/termos-terminalrc" "$HOME/.config/xfce4/terminal/terminalrc"
