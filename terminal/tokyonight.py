#!/usr/bin/env python3
"""Tokyo Night for the terminal only (foot). Idempotent.

The rest of the desktop keeps following `caelestia scheme`; the terminal gets a fixed palette:
  - ~/.config/foot/foot.ini  [colors-dark]: the 16 colours, fg/bg, selection, cursor, alpha
  - ~/.local/state/caelestia/sequences.txt: the same palette as OSC sequences (the dots'
    config.fish cats this file at every shell start, so it must not carry the scheme colours)
  - ~/.config/caelestia/cli.json  theme.enableTerm = false: stops `caelestia scheme` / wallpaper
    changes from rewriting sequences.txt and repainting every open terminal

Usage: tokyonight.py [--alpha 0.90] [--live]     (--live also repaints terminals that are open now)
Undo:  restore foot.ini / sequences.txt / cli.json from the install backup, then `caelestia scheme set …`.
"""
import json
import os
import re
import sys
from pathlib import Path

# Tokyo Night "night" (folke/tokyonight.nvim terminal palette) on a darker ground: the user asked
# for a "dark tokyo night", so the background is 11121d instead of 1a1b26 and regular0 follows it.
# bright0 uses the comment colour (565f89) instead of 414868 so dim text such as fish
# autosuggestions stays readable on the bg.
TN = {
    "foreground": "c0caf5", "background": "11121d",
    "selection-foreground": "c0caf5", "selection-background": "283457",
    "urls": "73daca", "cursor": "11121d c0caf5",
    "regular0": "0c0d14", "regular1": "f7768e", "regular2": "9ece6a", "regular3": "e0af68",
    "regular4": "7aa2f7", "regular5": "bb9af7", "regular6": "7dcfff", "regular7": "a9b1d6",
    "bright0": "565f89", "bright1": "ff899d", "bright2": "9fe044", "bright3": "faba4a",
    "bright4": "8db0ff", "bright5": "c7a9ff", "bright6": "a4daff", "bright7": "c0caf5",
}
EXTRA = {16: "7aa2f7", 17: "9ece6a", 18: "bb9af7"}  # the dots' primary / secondary / tertiary slots (fastfetch uses them)

cfg = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
state = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state"))
args = sys.argv[1:]
alpha = args[args.index("--alpha") + 1] if "--alpha" in args else "0.90"


def osc(c: str, *i: int) -> str:
    return f"\x1b]{';'.join(map(str, i))};rgb:{c[0:2]}/{c[2:4]}/{c[4:6]}\x1b\\"


def sequences() -> str:
    s = osc(TN["foreground"], 10) + osc(TN["background"], 11) + osc(TN["foreground"], 12) + osc(TN["selection-background"], 17)
    for n in range(8):
        s += osc(TN[f"regular{n}"], 4, n)
    for n in range(8):
        s += osc(TN[f"bright{n}"], 4, 8 + n)
    for n, c in EXTRA.items():
        s += osc(c, 4, n)
    return s


def set_keys(text: str, section: str, pairs: dict) -> str:
    """Set key=value pairs inside [section] (created at the end if missing), keeping everything else."""
    m = re.search(rf"^\[{re.escape(section)}\]\n", text, flags=re.M)
    if not m:
        text = text.rstrip("\n") + f"\n\n[{section}]\n"
        m = re.search(rf"^\[{re.escape(section)}\]\n", text, flags=re.M)
    start = m.end()
    nxt = re.search(r"^\[", text[start:], flags=re.M)
    end = start + nxt.start() if nxt else len(text)
    body = text[start:end]
    for k, v in pairs.items():
        if re.search(rf"^{re.escape(k)}=", body, flags=re.M):
            body = re.sub(rf"^{re.escape(k)}=.*$", f"{k}={v}", body, flags=re.M)
        else:
            body = body.rstrip("\n") + f"\n{k}={v}\n"
    if nxt and not body.endswith("\n\n"):
        body = body.rstrip("\n") + "\n\n"
    return text[:start] + body + text[end:]


# 1 foot.ini
foot = cfg / "foot/foot.ini"
if foot.is_file():
    old = foot.read_text()
    new = set_keys(old, "colors-dark", {**TN, "alpha": alpha, "alpha-mode": "matching", "blur": "yes"})
    if new != old:
        bak = foot.with_name("foot.ini.bak-tokyonight")
        if not bak.exists():
            bak.write_text(old)
        foot.write_text(new)
    print(f"foot.ini: Tokyo Night, alpha {alpha}")

# 2 sequences.txt
seq = state / "caelestia/sequences.txt"
seq.parent.mkdir(parents=True, exist_ok=True)
seq.write_text(sequences())
print(f"{seq}: Tokyo Night")

# 3 cli.json
cli = cfg / "caelestia/cli.json"
data = json.loads(cli.read_text()) if cli.is_file() else {}
if data.setdefault("theme", {}).get("enableTerm") is not False:
    data["theme"]["enableTerm"] = False
    cli.write_text(json.dumps(data, indent=2) + "\n")
print("cli.json: theme.enableTerm = false (scheme changes leave the terminal alone)")

# 4 optional: repaint open terminals, the way `caelestia scheme` does
if "--live" in args:
    n = 0
    for pt in Path("/dev/pts").iterdir():
        if pt.name.isdigit():
            try:
                fd = os.open(str(pt), os.O_WRONLY | os.O_NONBLOCK | os.O_NOCTTY)
                try:
                    os.write(fd, sequences().encode())
                    n += 1
                finally:
                    os.close(fd)
            except OSError:
                pass
    print(f"repainted {n} open terminals")
