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
| `open` | searchable list of apps |
| `open <name>` | start an app |
| `win` | bring back any window |
| `dash` | welcome screen |
| `help-termos` | all commands and keys |
| `exit-termos` | close the desktop |

Keys: Alt+Tab switch, Alt+F9 minimize, Alt+F10 maximize, Alt+F4 close, Ctrl+Shift+N new terminal.

## The real install

`termos-setup.sh` turns a minimal Debian 13 VM into TermOS with auto-login and boot straight into the void. Run it only inside the VM: `sudo bash termos-setup.sh`.
