# TermOS

An OS with no desktop: a terminal-style TermOS wallpaper, one terminal in JetBrains Mono, and a small centred dock with a single terminal icon (click it for a new terminal). Every app opens from the terminal, and windows can still move, minimize and close.

## Try it in the browser (no install, no admin)

1. On this repo page: **Code > Codespaces > Create codespace on main**.
2. Wait for setup to finish (first time takes a few minutes).
3. Open the **Ports** tab, click the globe next to **TermOS screen (6080)**.
4. Click `vnc.html`, then **Connect**. That's TermOS.

Closed it? Type `termos-start` in the Codespace terminal.
Stop the Codespace when you're done so your free hours last.

## Commands

| Command | What it does |
|---|---|
| `open` / `open <name>` | searchable list of apps / start one |
| `win` | list open apps, bring one to the front |
| `files` | ranger file manager with picture previews |
| `music` | cmus player with a cava visualiser (songs in `~/Music`) |
| `games` | Tetris, Snake, 2048, Space Invaders, Pac-Man, Sudoku and more |
| `theme` / `theme <name>` | colours: green, blue, amber, purple, red, pink, cyan, white |
| `clock` / `clock <style>` | clock pane style: digital, analog, dots, big, binary, words, minimal (`clock next` cycles) |
| `layout` / `layout dex` / `layout classic` | switch the screen layout: classic (animations) or dex (sci-fi panels: clock, system, CPU, memory, processes, network globe and traffic, files) |
| `wallpaper on` / `off` | faint TermOS wallpaper behind the terminal |
| `saver` | screensaver now (starts by itself after 5 min idle on the ISO) |
| `lock` | lock screen (Alt+L, or 10 min idle on the ISO) |
| `wifi` | pick a Wi-Fi network and connect |
| `save-setup` | live USB: keep files and settings after reboot |
| `install-termos` | put TermOS on the disk |
| `update-termos` | newest TermOS + system updates |
| `welcome` | first-boot tour again |
| `help-termos` | every command and key (Alt+H) |

Keys: Alt+Tab / Alt+Shift+Tab switch apps, Alt+F4 close, Alt+F9 minimise, Alt+F10 maximise / restore down, Alt+Z zoom a pane, Alt+L lock, Alt+H help.

Apps in panes (1.3): the easy way is the grid button on every app's title bar (or right-click the title bar). Click it, pick a pane by name (Clock, Aquarium, Fire, Terminal...) and the app fills that pane, replacing the animation; *Back to a normal window* in the same menu takes it out. You can also restore an app down and drag it onto any pane (clock, aquarium, fire, the terminal...) and it fits that pane exactly, replacing the animation. Or right-click a pane and pick *Put an open app here* / *Open a new app here*. *Give back the animation* takes the app out and restores the pane. Alt+D docks an app into the current pane.

New in 1.4: saved layouts (`layout save NAME`, `layout coding|writing|media`), workspaces (Super+1..4, dots on the status bar), snap keys (Super+arrows), notifications (`notes`, `dnd`), quick settings (Alt+S / `settings`), the command palette (Alt+Space), screenshots (PrtSc / `shot`), a live system graph pane (`pane graph`), plugin panes (`~/.config/termos/panes/`, see `termos-help plugins`), the app store (`store`), sounds (`sounds off`), and a boot splash with the version and boot progress.

## The ISO

Download `termos-1.4-amd64.iso` from Releases, write it to a USB stick (balenaEtcher, Rufus or Ventoy) and boot it. Login: `termos`, password `live`. Pick **Install TermOS** in the boot menu to install.

## The real install

`termos-setup.sh` turns a minimal Debian 13 VM into TermOS with auto-login and boot straight into the void. Run it only inside the VM: `sudo bash termos-setup.sh`.
