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
  restart-termos    reload the desktop (after an update)
  exit-termos       close the desktop (termos-start brings it back)

  Alt+Tab           switch windows (includes minimized ones)
  Alt+F9            minimize the current window
  Alt+F10           maximize / restore
  Alt+F4            close
  Ctrl+Shift+N      new terminal window
HELP
}

restart-termos() {
  setsid -f bash -c 'sleep 3; termos-start' >/dev/null 2>&1
  exit-termos
}

exit-termos() {
  touch "$HOME/.cache/termos-exit"
  pkill -u "$USER" -x xfce4-terminal
}

# Show the welcome screen in each new terminal window
case $- in *i*) [ -n "${DISPLAY:-}" ] && dash ;; esac
# <<< TermOS <<<
