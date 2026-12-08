# >>> TermOS >>>
export TZ=Asia/Kolkata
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
  if command -v neofetch >/dev/null 2>&1; then
    neofetch --config /usr/local/share/termos/neofetch.conf \
      --ascii /usr/local/share/termos/termos-logo.txt --ascii_colors ${TERMOS_LOGO_COLOR:-10} ${TERMOS_LOGO_COLOR:-10} --colors ${TERMOS_LOGO_COLOR:-10} 7 7 ${TERMOS_LOGO_COLOR:-10} 7 7
  else
    echo "  TermOS"
    echo "  $(date '+%A, %d %B %Y  %H:%M')"
    echo "  up $(uptime -p | sed 's/^up //')"
    free -h | awk '/^Mem:/ {print "  RAM used " $3 " of " $2}'
  fi
  echo
  echo "  open  pick an app    win  switch apps    help-termos  all commands"
  echo
}

help-termos() { termos-help; }

# More TermOS commands (each is a small program in /usr/local/bin)
files()          { termos-files "$@"; }
music()          { termos-music "$@"; }
games()          { termos-games "$@"; }
saver()          { termos-saver "$@"; }
welcome()        { termos-welcome "$@"; }
wallpaper()      { termos-wallpaper "$@"; }
save-setup()     { termos-persist "$@"; }
install-termos() { termos-install "$@"; }
update-termos()  { termos-update "$@"; }

# restart-termos -> rebuild the TermOS screen (the session brings it back)
restart-termos() {
  tmux -L termos kill-server 2>/dev/null
  pkill -u "$USER" -x xfce4-terminal
}

# wifi -> pick a network and connect (wifi on / wifi off)
wifi() { termos-wifi "$@"; }

exit-termos() {
  touch "$HOME/.cache/termos-exit"
  tmux -L termos kill-server 2>/dev/null
  pkill -u "$USER" -x xfce4-terminal
}

lock() { termos-lock; }

# clock          -> pick a clock style from a list
# clock analog   -> switch straight to one (the clock pane changes live)
# clock next     -> the next style
clock() {
  local styles s="$1"; styles=$(termos-clock --list)
  if [ -z "$s" ]; then
    s=$(printf '%s\n' $styles | fzf --prompt='clock > ' --height=12 --reverse)
    [ -z "$s" ] && return
  fi
  if [ "$s" = next ]; then
    local cur; cur=$(cat "$HOME/.config/termos/clock" 2>/dev/null || echo digital)
    s=$(printf '%s\n' $styles | awk -v c="$cur" 'NR==1{f=$0} p{print; exit} $0==c{p=1} END{if(p&&!printed)print f}' | head -1)
  fi
  case " $styles " in *" $s "*) ;; *) echo "Clock styles: $styles"; return 1 ;; esac
  mkdir -p "$HOME/.config/termos"; echo "$s" > "$HOME/.config/termos/clock"
  echo "Clock set to $s."
}

# layout          -> pick a screen layout from a list
# layout dex      -> the sci-fi layout (system panels, shell, files, network)
# layout classic  -> the animated layout (aquarium, clock, matrix, fire ...)
layout() {
  local l="$1"
  if [ -z "$l" ]; then
    l=$(printf '%s\n' classic dex | fzf --prompt='layout > ' --height=8 --reverse)
    [ -z "$l" ] && return
  fi
  case "$l" in classic|dex) ;; *) echo "Layouts: classic dex"; return 1 ;; esac
  mkdir -p "$HOME/.config/termos"; echo "$l" > "$HOME/.config/termos/layout"
  if [[ "${TMUX:-}" == */termos,* ]]; then
    termos-screen --switch "$l"
  else
    echo "Layout set to $l. It shows the next time the screen starts (restart-termos)."
  fi
}

zoom() { tmux -L termos resize-pane -Z; }

# theme          -> pick a colour theme from a list
# theme blue     -> switch straight to that theme
# Changes the terminal, pane borders, logo and prompt colours.
TERMOS_THEMES="green blue amber purple red pink cyan white"
_termos_theme_vals() {
  # accent fg bg selection border logo-colour(0-15)
  case "$1" in
    green)  echo "#5affaf #cfe8dc #060d0a #1e4a3c #1e3a30 10" ;;
    blue)   echo "#5ab4ff #d4e4f7 #060a12 #1e3a5a #1e2e44 12" ;;
    amber)  echo "#ffb000 #f2e2c4 #0f0a03 #4a3a1e #3a2e14 11" ;;
    purple) echo "#c792ea #e6dcf2 #0b0712 #3c2a52 #2e2040 13" ;;
    red)    echo "#ff5f6d #f2d4d6 #120607 #521e24 #3a1a1e 9" ;;
    pink)   echo "#ff79c6 #f7dcec #12060d #52203e #3e1a30 13" ;;
    cyan)   echo "#4fd6be #d2f2ec #061210 #1e4a44 #1a3a34 14" ;;
    white)  echo "#ffffff #e0e0e0 #0a0a0a #3a3a3a #2a2a2a 15" ;;
    *) return 1 ;;
  esac
}
_termos_load_theme() {
  TERMOS_THEME=$(cat "$HOME/.config/termos/theme" 2>/dev/null || echo green)
  _termos_theme_vals "$TERMOS_THEME" >/dev/null || TERMOS_THEME=green
  read -r TERMOS_ACCENT _ _ _ _ TERMOS_LOGO_COLOR <<<"$(_termos_theme_vals "$TERMOS_THEME")"
  local r=$((16#${TERMOS_ACCENT:1:2})) g=$((16#${TERMOS_ACCENT:3:2})) b=$((16#${TERMOS_ACCENT:5:2}))
  PS1="\[\e[1;38;2;${r};${g};${b}m\]\u@termos\[\e[0m\]:\[\e[38;2;${r};${g};${b}m\]\w\[\e[0m\]\$ "
}
theme() {
  local t="$1"
  if [ -z "$t" ]; then
    t=$(printf '%s\n' $TERMOS_THEMES | fzf --prompt='theme > ' --height=12 --reverse)
    [ -z "$t" ] && return
  fi
  local v; v=$(_termos_theme_vals "$t") || { echo "Themes: $TERMOS_THEMES"; return 1; }
  local acc fg bg sel border logo
  read -r acc fg bg sel border logo <<<"$v"
  mkdir -p "$HOME/.config/termos" "$HOME/.config/xfce4/terminal"
  echo "$t" > "$HOME/.config/termos/theme"
  local rc="$HOME/.config/xfce4/terminal/terminalrc"
  [ -f "$rc" ] || printf '[Configuration]\n' > "$rc"
  local k val
  for k in ColorForeground ColorBackground ColorCursor ColorSelection; do
    case $k in
      ColorForeground) val=$fg ;; ColorBackground) val=$bg ;;
      ColorCursor) val=$acc ;; ColorSelection) val=$sel ;;
    esac
    if grep -q "^$k=" "$rc"; then sed -i "s|^$k=.*|$k=$val|" "$rc"; else echo "$k=$val" >> "$rc"; fi
  done
  # Bold text keeps the pane's colour (so the fire is all one colour)
  if grep -q "^ColorBoldUseDefault=" "$rc"; then sed -i "s|^ColorBoldUseDefault=.*|ColorBoldUseDefault=TRUE|" "$rc"; else echo "ColorBoldUseDefault=TRUE" >> "$rc"; fi
  printf 'set -g pane-border-style "fg=%s"\nset -g pane-active-border-style "fg=%s"\nset -g status-style "bg=%s,fg=%s"\nset -g status-left " #[bold,fg=%s]TermOS#[default]  Alt+H help "\nset -g status-right "#[fg=%s]#(termos-status)"\n' \
    "$border" "$acc" "$sel" "$fg" "$acc" "$acc" > "$HOME/.config/termos/tmux-theme.conf"
  tmux -L termos source-file "$HOME/.config/termos/tmux-theme.conf" 2>/dev/null
  # recolour the aquarium and fire right away
  local p
  for p in $(tmux -L termos list-panes -a -F '#{pane_id} #{@tint}' 2>/dev/null | awk '$2==1{print $1}'); do
    tmux -L termos set -p -t "$p" window-style "fg=$acc"
    tmux -L termos set -p -t "$p" window-active-style "fg=$acc"
  done
  [ -f "$HOME/.config/termos/wallpaper" ] && termos-wallpaper on >/dev/null
  _termos_load_theme
  echo "Theme set to $t. Type restart-termos to recolour the matrix rain too."
}
_termos_load_theme

# Show the welcome screen in each new terminal window
case $- in *i*) [ -n "${DISPLAY:-}" ] && dash ;; esac
# <<< TermOS <<<
