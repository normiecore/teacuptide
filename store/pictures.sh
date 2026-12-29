#!/bin/bash
# Takes the App Store's pictures from the real game and puts the words on. Needs Linux with xvfb, Vulkan's software
# driver (lavapipe) and Pillow; about ten minutes. VK_ICD_FILENAMES says where that driver is.
#     store/pictures.sh OUT_FOLDER [crab river ...]
# "river", "supper", "town", "pool" and "book" can be taken too, and have no words.
# SMALL=1 keeps them phone-sized and leaves the words off, for choosing.
# Each picture is a run of its own: a home is opened once, from its beginning. The checks after a run may say FAILED,
# because the pictures change things that a player couldn't. What counts is the line that begins KEPT.
set -u
cd "$(dirname "$0")/.."
out=$(mkdir -p "$1" && cd "$1" && pwd); shift
raw="$out/raw"; mkdir -p "$raw"
godot=${GODOT:-$(ls ~/.cache/shellbound-godot/*/Godot*.x86_64 | tail -1)}
take() {  # script, name
	XDG_DATA_HOME=$(mktemp -d) timeout 900 xvfb-run -a -s "-screen 0 1400x3000x24" "$godot" --path game \
		--rendering-driver vulkan --rendering-method mobile --audio-driver Dummy --resolution 390x844 --fixed-fps 30 \
		-s "res://tests/$1.gd" -- "$raw" > "$raw/$2.log" 2>&1
	grep -h "^KEPT\|SCRIPT ERROR" "$raw/$2.log" || echo "NOT TAKEN $2: see $raw/$2.log"
}
for name in ${@:-crab cup tea knits village friends indoors}; do
	if [ "$name" = friends ]; then
		ONLY=write take store_pictures write > /dev/null  # Keeps home.json, and no picture.
		HOME_FILE="$raw/home.json" take store_visit friends
	else
		ONLY=$name take store_pictures "$name"
	fi
done
[ -n "${SMALL:-}" ] || python3 store/captions.py "$raw" "$out"
