#!/bin/bash
# Makes the improved copies of the game's models in game/look/better/: rounder, with stored soft light, and with simpler
# copies for when they are small on the screen. Rough copies that only throw a shadow go in game/look/shades/, and spare
# ones for a view with too much in it in game/look/spares/. Run it after
# changing any model, or that model falls back to its plain shape. Only models that changed are baked, and each has its own
# file, so branches that both ran this can be merged; run it once more after such a merge. Needs Python with
# `pip install bpy numpy meshoptimizer`, and xvfb-run on Linux.
#   scripts/improve-meshes.sh [all]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$(scripts/install-godot.sh)}" python="${PYTHON:-python3}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p game/look/better
"$godot" --headless --path game --import > /dev/null 2>&1 || true
PLAIN=1 xvfb-run -a "$godot" --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 64x64 -s res://tests/collect.gd -- "$work/plain" > "$work/said" 2>&1 || true
grep different "$work/said" || { cat "$work/said" >&2; echo "The models could not be collected" >&2; exit 1; }
"$python" game/tools/bake.py "$work/plain" "$work/better" game/look/better "$@"
"$godot" --headless --path game -s res://tests/store.gd -- "$work/better" | grep stored
"$godot" --headless --path game -s res://tests/grow_shell.gd 2>&1 | grep stored || true  # Out of the shell it starts with.
"$godot" --headless --path game -s res://tests/store_shades.gd 2>&1 | grep stored
"$godot" --headless --path game -s res://tests/spares.gd -- out "$work/whole" 2>&1 | grep spare
"$python" game/tools/spares.py "$work/whole" "$work/spares"
"$godot" --headless --path game -s res://tests/spares.gd -- in "$work/spares" 2>&1 | grep stored
du -sh game/look/better
