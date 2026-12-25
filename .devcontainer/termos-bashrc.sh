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
  echo "  open  pick an app    store  get apps    Alt+Space  search everything    help-termos  all commands"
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
settings()       { termos-settings "$@"; }     # quick settings (Alt+S)
store()          { termos-store "$@"; }        # app store
shot()           { termos-shot "$@"; }         # screenshot: shot, shot region, shot window, shot pane
notes()          { termos-notify --list; }     # notifications so far
dnd()            { termos-notify --dnd "${1:-toggle}"; }   # do not disturb on/off
sounds()         { termos-sound "${1:-status}"; }          # sounds on/off
palette()        { termos-palette "$@"; }      # search everything (Alt+Space)
ws()             { termos-dock ws "${1:?usage: ws 1-4}"; } # go to a workspace
# 1.5
clips()          { termos-clip "$@"; }         # clipboard history (Alt+V)
screens()        { termos-monitors "$@"; }     # more than one screen (Super+P)
net()            { termos-net "$@"; }          # network and Bluetooth
bt()             { termos-net bt; }            # Bluetooth devices
backup()         { termos-backup "$@"; }       # back up / restore your setup
todo()           { termos-todo "$@"; }         # to-dos in ~/notes/todo.md
agenda()         { termos-todo agenda "$@"; }  # plans in ~/notes/agenda.md
arcade()         { termos-games "$@"; }        # every game in one list
greeter()        { termos-greeter "$@"; }      # login screen: greeter --preview

# pane            -> pick what the pane you are in shows (clock, fire, graph, weather ...)
# pane graph      -> switch straight to one
pane() {
  local k="$1" id="${TMUX_PANE:-}"
  [ -z "$id" ] && { echo "Run pane inside the TermOS screen."; return 1; }
  if [ -z "$k" ]; then
    k=$(termos-dock panes | fzf --prompt='show in this pane > ' --height=14 --reverse | awk '{print $1}')
    [ -z "$k" ] && return
  fi
  termos-dock set "$id" "$k" || echo "Pane programs: $(termos-dock panes | awk '{printf "%s ", $1}')"
}

# restart-termos -> rebuild the TermOS screen (the session brings it back)
restart-termos() {
  termos-dock release-all 2>/dev/null
  tmux -L termos kill-server 2>/dev/null
  pkill -u "$USER" -x xfce4-terminal
}

# wifi -> pick a network and connect (wifi on / wifi off)
wifi() { termos-wifi "$@"; }

exit-termos() {
  touch "$HOME/.cache/termos-exit"
  termos-dock release-all 2>/dev/null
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

# layout             -> pick a layout: classic, dex or one you saved
# layout dex         -> the sci-fi layout (system panels, shell, files, network)
# layout classic     -> the animated layout (aquarium, clock, matrix, fire ...)
# layout save NAME   -> save the screen as it is now: its panes and the apps in them
# layout NAME        -> open a saved layout (coding, writing, media come built in)
#                       on a new workspace;  layout list / layout rm NAME
layout() {
  local l="$1"
  case "$l" in
    save) [ -z "$2" ] && { echo "usage: layout save NAME"; return 1; }; termos-dock layout save "$2"; return ;;
    rm)   [ -z "$2" ] && { echo "usage: layout rm NAME"; return 1; }; termos-dock layout rm "$2"; return ;;
    list) echo "classic        screen layout"; echo "dex            screen layout"; termos-dock layout list; return ;;
  esac
  if [ -z "$l" ]; then
    l=$( { printf '%s\n' "classic        screen layout" "dex            screen layout"; termos-dock layout list 2>/dev/null; } |
         fzf --prompt='layout > ' --height=14 --reverse | awk '{print $1}')
    [ -z "$l" ] && return
  fi
  case "$l" in
    classic|dex)
      mkdir -p "$HOME/.config/termos"; echo "$l" > "$HOME/.config/termos/layout"
      if tmux -L termos has-session 2>/dev/null; then
        termos-screen --switch "$l"
      else
        echo "Layout set to $l. It shows the next time the screen starts (restart-termos)."
      fi ;;
    *)
      if termos-dock layout list 2>/dev/null | awk '{print $1}' | grep -qx -- "$l"; then
        termos-dock layout load "$l"
      else
        echo "No layout called '$l'. Layouts: classic dex $(termos-dock layout list 2>/dev/null | awk '{printf "%s ", $1}')"; return 1
      fi ;;
  esac
}

zoom() { tmux -L termos resize-pane -Z; }

# theme          -> pick a colour theme from a list
# theme blue     -> switch straight to that theme
# theme new NAME #ff8c3a -> make your own from one colour; theme rm NAME deletes it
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
    *) [ -f "$HOME/.config/termos/themes/$1" ] && termos-theme vals "$1" 2>/dev/null || return 1 ;;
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
  case "$t" in
    new) shift; termos-theme new "$@" || return 1
         read -rp "Use it now? [Y/n] " a; [ "$a" = n ] || theme "$(echo "$1" | tr 'A-Z' 'a-z')"; return ;;
    rm|list|preview) termos-theme "$@"; return ;;
  esac
  if [ -z "$t" ]; then
    t=$( { termos-theme list 2>/dev/null || printf '%s\n' $TERMOS_THEMES; } | fzf --prompt='theme > ' --height=14 --reverse \
      --header='Enter: use it    (make your own: theme new NAME #RRGGBB)' --preview='termos-theme preview {}' --preview-window=down,3)
    [ -z "$t" ] && return
  fi
  local v; v=$(_termos_theme_vals "$t") || { echo "Themes: $(termos-theme list 2>/dev/null | tr '\n' ' ')"; return 1; }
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
  printf 'set -g pane-border-style "fg=%s"\nset -g pane-active-border-style "fg=%s"\nset -g status-style "bg=%s,fg=%s"\nset -g status-left " #[bold,fg=%s]TermOS#[default]  Alt+H help "\nset -g status-right "#[fg=%s]#(termos-status)"\nset -g window-status-current-style "fg=%s,bold"\n' \
    "$border" "$acc" "$sel" "$fg" "$acc" "$acc" "$acc" > "$HOME/.config/termos/tmux-theme.conf"
  tmux -L termos source-file "$HOME/.config/termos/tmux-theme.conf" 2>/dev/null
  # recolour the aquarium and fire right away
  local p
  for p in $(tmux -L termos list-panes -a -F '#{pane_id} #{@tint}' 2>/dev/null | awk '$2==1{print $1}'); do
    tmux -L termos set -p -t "$p" window-style "fg=$acc"
    tmux -L termos set -p -t "$p" window-active-style "fg=$acc"
  done
  [ -f "$HOME/.config/termos/wallpaper" ] && termos-wallpaper on >/dev/null
  termos-notify --theme >/dev/null 2>&1
  _termos_load_theme
  echo "Theme set to $t. Type restart-termos to recolour the matrix rain too."
}
_termos_load_theme

# Show the welcome screen in each new terminal window
case $- in *i*) [ -n "${DISPLAY:-}" ] && dash ;; esac
# <<< TermOS <<<
