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
      --ascii /usr/local/share/termos/termos-logo.txt --ascii_colors 10 10 --colors 2 7 7 2 7 7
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

help-termos() {
  cat <<'HELP'
  open              searchable list of apps
  open <name>       start an app, e.g. open firefox
  win               list open apps, pick one to bring to the front
  dash              welcome screen
  restart-termos    rebuild the TermOS screen (after an update)
  exit-termos       close the desktop (termos-start brings it back)
  wifi              connect to Wi-Fi (on the TermOS ISO)
  sudo apt install <app>   add more apps

  zoom              make this shell fill the screen (again to go back)

  Every app opens full screen.
  Alt+Tab           next app          Alt+Shift+Tab   previous app
  Alt+F4            close the app in front
  Alt+Z             zoom this shell (same as zoom)
  Click a pane      type in it
HELP
}

# restart-termos -> rebuild the TermOS screen (the session brings it back)
restart-termos() {
  tmux -L termos kill-server 2>/dev/null
  pkill -u "$USER" -x xfce4-terminal
}

# wifi -> connect to a network (TermOS ISO)
wifi() { nmtui; }

exit-termos() {
  touch "$HOME/.cache/termos-exit"
  tmux -L termos kill-server 2>/dev/null
  pkill -u "$USER" -x xfce4-terminal
}

zoom() { tmux -L termos resize-pane -Z; }

# Show the welcome screen in each new terminal window
case $- in *i*) [ -n "${DISPLAY:-}" ] && dash ;; esac
# <<< TermOS <<<
