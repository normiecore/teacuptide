#!/bin/sh
# Takes the picture on the map of the island again, after the island or a place on it has changed. Needs what places.py needs.
#   scripts/bake_map.sh        then look at game/look/tex/island_map.webp, and commit it
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$(ls "$HOME"/.cache/shellbound-godot/4.8/Godot*x86_64 | head -1)}
TEST_CLOCK=1798020000 TZ=UTC XDG_DATA_HOME=$(mktemp -d) VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json} \
	xvfb-run -a -s "-screen 0 390x844x24" "$GODOT" --path game --rendering-driver vulkan --rendering-method mobile \
	--audio-driver Dummy --resolution 390x844 --fixed-fps 15 -s res://tools/bake_map.gd
