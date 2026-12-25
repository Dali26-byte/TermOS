# TermOS colours for ranger: the accent of your TermOS theme (theme <name> changes it live
# the next time files opens).
import os
import subprocess

from ranger.colorschemes.default import Default
from ranger.gui.color import (black, blue, bold, cyan, default, green, magenta, normal, red,
                              reverse, white, yellow)

_BASE = {"green": green, "blue": blue, "amber": yellow, "purple": magenta, "pink": magenta,
         "red": red, "cyan": cyan, "white": white}


def _accent():
    try:
        t = open(os.path.expanduser("~/.config/termos/theme")).read().strip()
    except OSError:
        t = "green"
    if t not in _BASE:
        try:
            t = subprocess.run(["termos-theme", "base", t], capture_output=True, text=True).stdout.strip()
        except OSError:
            t = "green"
    return _BASE.get(t, green)


ACC = _accent()


class Scheme(Default):
    def use(self, context):
        fg, bg, attr = Default.use(self, context)
        if context.in_browser:
            if context.directory:
                fg = ACC
                attr |= bold
            if context.selected:
                attr = reverse | bold if context.directory else reverse
        elif context.in_titlebar:
            if context.hostname or context.directory:
                fg = ACC
            attr |= bold
        elif context.in_statusbar:
            if context.permissions and context.good:
                fg = ACC
        if context.border:
            fg = ACC
        return fg, bg, attr
