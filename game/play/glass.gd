class_name Glass
extends RefCounted
## What is screwed on the front of the camera: one of the player's lenses, how long it is, what it is focused on, and the aperture
## and the shutter, which look after themselves until somebody sets them. play/postcards.gd holds it and ui/camera_page.gd shows
## it. Which one was on and how long each was is in state.lenses (core/lenses.gd). Of the rest nothing is saved but three numbers in a picture's own line (play/drawn_again.gd).
##
## Lengths are those of a camera with full-frame film, 24 by 36 mm, as photographers count them, and each sees what it would there,
## measured from corner to corner: 84 degrees with 24 mm, 23 with 105. Blur is worked out as in a real lens, too.

const FILM := 33.27  ## How high this picture is on film, in mm, with its corners as far apart as those of 24 by 36.
## Where each slides from and to, where it stops on the way, and its widest aperture. The macro is 100 mm long and counts in how large somebody is
## in the picture, which is how near it goes, and `follows` is for those that are no use without somebody to point them at.
const LENSES := {
	"kit": {"name": "24–105 f/4", "stops": [24.0, 35.0, 50.0, 85.0, 105.0], "wide": 4.0},
	"long": {"name": "100–400 f/5.6", "stops": [100.0, 135.0, 200.0, 300.0, 400.0], "wide": 5.6, "first": 300.0, "follows": true},
	"macro": {"name": "100 f/2.8 macro", "stops": [1.0, 1.5, 2.0], "wide": 2.8, "follows": true},
	"wide": {"name": "16–35 f/2.8", "stops": [16.0, 20.0, 24.0, 35.0], "wide": 2.8},
	"night": {"name": "50 f/1.2", "stops": [50.0], "wide": 1.2},
	"tripod": {"name": "Tripod", "stops": [24.0, 35.0, 50.0, 85.0, 105.0], "wide": 4.0},  # The first lens, standing still for a whole day (play/lapse.gd).
}
const FIRST := 35.0  ## How long the first lens is until somebody has slid it.
const FOLLOWS := 85.0  ## From this length on, the view turns after whoever it is focused on.
const APERTURES := [1.2, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0, 22.0]
const TIMES := [8000.0, 4000.0, 2000.0, 1000.0, 500.0, 250.0, 125.0, 60.0, 30.0, 15.0, 8.0]
const NEEDS := {"day": 14, "dawn": 11, "dusk": 11, "night": 8}  ## What the light asks for, on the scale photographers use.
const VIEWS := {"day": 11.0, "dawn": 5.6, "dusk": 5.6}  ## The aperture for a view with nobody in particular in it.
const MOST := 3.0  ## Stops too dark or too light that are shown. Past that nothing can be made out.
const SOFTEST := 0.09  ## Of the height of the picture: no spot of light grows larger.
const MACRO := 100.0  ## How long the macro is.
const FILLS := 2.6  ## How many times as high as somebody the picture is, with the macro at 1.

var lens := "kit"
var slid := FIRST  ## How long it is, or how large the macro shows somebody.
var aperture := 0.0  ## What somebody has set it to, or 0 while it looks after itself.
var time := 0.0  ## The same for the shutter, as a part of a second: 250 is 1/250.
var sharp_at := 0.0  ## Metres in front of the camera, or 0 before it has looked.
var on_somebody := false  ## It is focused on somebody or something that was touched.


func stops() -> Array:
	return LENSES[lens].stops


## `at` is how long it was the last time, if it has been on before.
func put(which: String, at := 0.0) -> void:
	lens = which
	slid = clampf(at, stops()[0], stops()[-1]) if at > 0.0 else LENSES[which].get("first", FIRST if which in ["kit", "tripod"] else stops()[0])
	if aperture > 0.0:
		aperture = maxf(aperture, LENSES[which].wide)


func is_on_tripod() -> bool:
	return lens == "tripod"


func is_macro() -> bool:
	return lens == "macro"


## Whether the view turns after whoever it is focused on.
func goes_to_them() -> bool:
	return LENSES[lens].get("follows", false) or on_somebody and slid >= FOLLOWS


## Its length in millimetres.
func length() -> float:
	return MACRO if is_macro() else slid


## How near the macro has to be to somebody so high for them to be as large in the picture as it is set to.
func works_from(tall: float) -> float:
	return MACRO * maxf(tall, 0.05) * FILLS / (FILM * slid) if is_macro() else 0.0


## How high the view is a metre away with a lens of so many millimetres.
static func high_of(mm: float) -> float:
	return FILM / mm


static func length_of(high: float) -> float:
	return FILM / maxf(high, 0.01)


func is_auto() -> bool:
	return aperture == 0.0 and time == 0.0


func apertures() -> Array:
	return APERTURES.filter(func(f: float) -> bool: return f >= LENSES[lens].wide)


## What the two are in this light, {aperture, time, off}. Whichever nobody has set goes after the other, and `off` is how many
## stops too light the picture will be, or too dark when it is less than 0.
func pair(light: String) -> Dictionary:
	var needs := pow(2.0, float(NEEDS.get(light, 14)))
	var f := aperture
	if f == 0.0 and time > 0.0:
		f = _nearest(apertures(), sqrt(needs / time))
	elif f == 0.0:
		f = LENSES[lens].wide if on_somebody or lens not in ["kit", "wide"] else maxf(VIEWS.get(light, 0.0), LENSES[lens].wide)
	var t := time if time > 0.0 else _nearest(TIMES, needs / (f * f))
	var off := log(needs / (f * f * t)) / log(2.0)
	return {"aperture": f, "time": t, "off": 0.0 if absf(off) < 0.75 else clampf(off, -MOST, MOST)}


## Out of these, the one that is the fewest stops away.
static func _nearest(all: Array, to: float) -> float:
	return all.reduce(func(best: float, each: float) -> float: return each if absf(log(each / to)) < absf(log(best / to)) else best)


## Switched off, both stay where they stand. Switched on, they look after themselves again.
func set_auto(on: bool, light: String) -> void:
	var now_at := pair(light)
	aperture = 0.0 if on else now_at.aperture
	time = 0.0 if on else now_at.time


## How large a far point of light becomes, as a part of the height of the picture.
static func blur_of(mm: float, number: float, at: float) -> float:
	return minf(mm * mm / (number * maxf(at, 0.5) * 1000.0 * FILM), SOFTEST)


## What belongs to a picture besides where it was taken from, or {} when it is as plain as ever. `high` is its height a metre away.
func now(high: float, light: String) -> Dictionary:
	var its := pair(light)
	var blur := 0.0
	if sharp_at > 0.0 and (not is_auto() or on_somebody or lens != "kit" and lens != "wide"):
		blur = blur_of(length_of(high), its.aperture, sharp_at)
	var open_for: float = 0.0 if is_auto() else 1.0 / its.time  # Left to itself it holds still, however dark it is.
	if blur < 0.0008 and its.off == 0.0 and open_for == 0.0:
		return {}
	return {"at": sharp_at, "blur": blur, "light": its.off, "for": open_for}


## Makes a camera see like that. `high` is how many dots of the drawing the height of the picture takes. {} is plain again.
static func put_on(camera: Camera3D, glass: Dictionary, high: float) -> void:
	var size := float(glass.get("blur", 0.0)) * high
	if size < 1.0:
		camera.attributes = null
	else:
		var a := camera.attributes as CameraAttributesPractical
		if a == null:
			a = CameraAttributesPractical.new()
			camera.attributes = a
		var at := maxf(float(glass.at), 0.5)
		a.dof_blur_far_enabled = true
		a.dof_blur_far_distance = at * 1.02
		a.dof_blur_far_transition = at * 2.0
		a.dof_blur_near_enabled = true
		a.dof_blur_near_distance = at * 0.98
		a.dof_blur_near_transition = at * 0.55
		a.dof_blur_amount = size * 0.75 / 128.0  # Godot counts half of it, in parts of 64 dots.
	if camera.environment:
		camera.environment.tonemap_exposure = pow(2.0, float(glass.get("light", 0.0)))


# --- In a picture's line ------------------------------------------------------------------------------------------


## The three numbers that are written down, or [] for a plain picture. What was smeared can't be drawn again, and is sharp then.
static func written(glass: Dictionary) -> Array:
	return [glass.at, glass.blur, glass.light] if glass.get("blur", 0.0) > 0.0 or glass.get("light", 0.0) != 0.0 else []


## From such numbers, whoever they come from.
static func read(from: Variant) -> Dictionary:
	if not (from is Array and from.size() == 3 and from.all(Mend.is_number)):
		return {}
	return {"at": clampf(from[0], 0.5, 400.0), "blur": clampf(from[1], 0.0, SOFTEST), "light": clampf(from[2], -MOST, MOST), "for": 0.0}
