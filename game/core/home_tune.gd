class_name HomeTune
extends RefCounted
## The tune of a home, picked out on the marimba. Saved in state.tune as {"notes": [one for each of STEPS, a bar of the
## marimba or QUIET]}. The bars are C D E G A over two octaves, so no two of them clash, nor with any of the game's own music.
## A step without a note lets the one before it ring on. Without any note there is no tune, and nobody hums.

const PLAYED_ON := "marimba"
const STEPS := 8
const BARS := 8
const QUIET := -1
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16]  ## The bars, in semitones above C.
const ENOUGH := 3  ## Fewer notes than this are hummed whole. It would hardly be the same tune by half.

## Who hums, and with which kind of throat (tools/sound/hums.py). Whoever isn't here has no voice to hum with, such as a
## butterfly. Named ones and people are by their own id, all others by their kind.
const THROATS := {
	"quokka": "soft", "kangaroo": "low", "wombat": "low", "echidna": "reed", "bandicoot": "small", "possum": "soft", "glider": "small", "bluetongue": "low", "goanna": "low",
	"water_dragon": "round", "gecko": "small", "tree_frog": "round", "platypus": "round", "water_rat": "small", "pool_turtle": "low", "mudskipper": "round",
	"lyrebird": "pipe", "bowerbird": "reed", "kingfisher": "pipe", "lorikeet": "reed", "galah": "reed", "bee_eater": "pipe", "fairy_wren": "small", "wagtail": "pipe",
	"honeyeater": "pipe", "frogmouth": "low", "owl": "soft", "flying_fox": "soft", "oystercatcher": "pipe", "plover": "pipe", "tern": "reed", "turnstone": "pipe",
	"gull": "reed", "egret": "reed", "swan": "reed", "pelican": "low", "swamphen": "reed", "little_penguin": "reed", "penguin": "reed", "kookaburra": "reed", "swallow": "small",
	"crab": "small", "giant": "low",
	"pim": "small", "bo": "small", "dilly": "small", "tuck": "small", "button": "small", "walter": "round", "pearl": "soft", "monty": "soft", "sid": "reed", "doris": "low",
	"norris": "reed", "ingrid": "reed", "agnes": "low", "marram": "soft", "nettle": "soft",
}


static func ensure(sim: Sim) -> void:
	sim.state.get_or_add("tune", {}).get_or_add("notes", [])


## As it is saved, always STEPS long.
static func notes(sim: Sim) -> Array:
	return tidy(sim.state.get("tune", {}).get("notes", []))


static func tidy(saved: Variant) -> Array:
	var out := []
	for i in STEPS:
		var n: Variant = saved[i] if saved is Array and i < saved.size() else QUIET
		out.append(int(n) if Mend.is_number(n) and int(n) >= 0 and int(n) < BARS else QUIET)
	return out


static func keep(sim: Sim, to: Array) -> void:
	sim.state.tune.notes = tidy(to) if count(to) > 0 else []
	sim.dirty = true


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.has("tune"):
		return
	var saved: Variant = state.tune.get("notes", [])
	if not saved is Array or not saved.is_empty() and (saved.size() != STEPS or saved.any(func(n: Variant) -> bool: return not Mend.is_number(n) or int(n) < QUIET or int(n) >= BARS)):
		said.append("tune.notes")
		state.tune.notes = tidy(saved) if saved is Array and count(tidy(saved)) > 0 else []


static func has(sim: Sim) -> bool:
	return count(notes(sim)) > 0


static func count(of: Array) -> int:
	return of.filter(func(n: int) -> bool: return n != QUIET).size()


## The notes to be heard: [step, bar, for how many steps]. A silence before the first of them is left out.
static func sung(of: Array) -> Array:
	var out := []
	for i in of.size():
		if of[i] == QUIET:
			continue
		var long := 1
		while i + long < of.size() and of[i + long] == QUIET:
			long += 1
		out.append([i - (out[0][3] if not out.is_empty() else i), of[i], long, i])
	return out.map(func(n: Array) -> Array: return n.slice(0, 3))


## One half of it, for somebody who only hums a snatch. "" is all of it.
static func part(of: Array, which: String) -> Array:
	if which == "" or count(of) < ENOUGH:
		return of
	var half := of.slice(0, STEPS / 2) if which == "first" else of.slice(STEPS / 2)
	return half if count(half) >= 2 else of


## The sound for a note and how far it is stretched: [name, pitch]. Never more than five semitones.
static func hum(throat: String, bar: int, long: int) -> Array:
	var up: int = SCALE[bar]
	var from := "c" if up <= 4 else "a"
	return ["hum_%s_%s%s" % [throat, from, "_long" if long > 1 else ""], pow(2.0, (up - (0 if from == "c" else 9)) / 12.0)]


## For the music box: the tune twice, the second time an octave of company under it, as a record in play/home/play.gd is
## written. It is [when in steps, semitones above C, loudness].
static func boxed(of: Array) -> Array:
	var out := []
	var tune := sung(of)
	for again in 2:
		for n: Array in tune:
			out.append([again * STEPS + n[0], SCALE[n[1]], 0.62 if n[0] % 4 == 0 else 0.52])
		for bar in 2:
			if again == 1:
				out.append([again * STEPS + bar * 4, [-12, -5][bar], 0.25])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out
