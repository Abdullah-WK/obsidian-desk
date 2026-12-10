#!/usr/bin/env python3
"""Apply the Smoke deck app palette (scheme/smoke-dark.txt: dark Tokyo Night) to every app that
follows `caelestia scheme`: GTK (through the gtk.css template), Qt, Firefox chrome, btop, fuzzel,
Hyprland's scheme file, the Graphite icons, Caelestia's own dashboard.

It works without root: caelestia-cli only reads named schemes from its package directory, so
instead of `caelestia scheme set` this writes the scheme state (name "onyx", flavour "smoke") and
calls the CLI's own apply step. The scheme then stays fixed: wallpaper changes do not recolour
apps (only the "dynamic" scheme follows the wallpaper).

Durable route (survives `caelestia scheme set` by name): install the file once as root, then set it:
    sudo install -Dm644 scheme/smoke-dark.txt <schemes dir>/onyx/smoke/dark.txt
    caelestia scheme set -n onyx -f smoke -m dark
Back to wallpaper colours:  caelestia scheme set -n dynamic -m dark -v tonalspot
"""
import json
import sys
from pathlib import Path

from caelestia.utils.paths import atomic_dump, scheme_path
from caelestia.utils.theme import apply_colours

src = Path(__file__).with_name("smoke-dark.txt")
colours = dict(line.split() for line in src.read_text().splitlines() if line.strip())
colours = {k: v.lower() for k, v in colours.items()}

if "--check" in sys.argv:
    print(f"{len(colours)} roles; background {colours['background']}, primary {colours['primary']}")
    sys.exit(0)

# keep a copy of the previous state next to it, once
prev = scheme_path.with_name("scheme.before-smoke.json")
if scheme_path.exists() and not prev.exists():
    prev.write_text(scheme_path.read_text())

atomic_dump(scheme_path, {"name": "onyx", "flavour": "smoke", "mode": "dark", "variant": "tonalspot", "colours": colours})
apply_colours(colours, "dark")
print("applied: onyx / smoke / dark")
