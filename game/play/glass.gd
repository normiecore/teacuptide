class_name Glass
extends RefCounted
## What is screwed on the front of the camera: one of three lenses, what it is focused on, and, for whoever wants to do it by
## hand, the aperture and the shutter. play/postcards.gd holds it and ui/camera_page.gd shows its buttons. Nothing of it is saved,
## but for three numbers in a picture's own line (play/drawn_again.gd).
##
## Lengths are those of a camera with film 36 mm high, as photographers count them. The normal lens is the view as the game has it
## anyway, so a picture taken without touching any of this is the same as it always was, and costs the same.
## Blur is worked out as in a real lens, except that the shorter lenses blur more than they would: what is photographed here
## stands ten metres off, where a real one of 50 mm would have everything sharp and its aperture would seem to do nothing.

const WIDE := 35.0
const LONG := 300.0
const LENSES := ["wide", "normal", "long"]
const FILM := 36.0
const STOPS := ["2.8", "4", "5.6", "8", "11", "16"]  ## Each lets in half as much light as the one before,
const TIMES := ["1000", "500", "250", "125", "60", "30", "15", "8"]  ## and each of these twice as much.
const NEEDS := {"day": 14, "dawn": 11, "dusk": 11, "night": 8}  ## What the light asks for, on the scale photographers use.
const FIRST := 13  ## The first of both lists, on that scale.
const MOST := 3.0  ## Stops too dark or too light that are shown. Past that nothing can be made out.
const USUAL := 2  ## The long lens without anybody's hand on it, in STOPS.
const SOFTEST := 0.09  ## Of the height of the picture: no spot of light grows larger.

static var by_hand := false  ## These stay as they were until the game is closed.
static var stop := 1
static var time := 0
static var chosen := false  ## Somebody has set the two themselves.

var lens := "normal"
var sharp_at := 0.0  ## Metres in front of the camera, or 0 before it has looked.


func length() -> float:
	return {"wide": WIDE, "long": LONG}.get(lens, 0.0)


## How high the view is a metre away with a lens of so many millimetres.
static func high_of(mm: float) -> float:
	return FILM / mm


static func length_of(high: float) -> float:
	return FILM / maxf(high, 0.01)


## How many stops too light a picture will be, or too dark when it is less than 0.
static func off_by(light: String) -> float:
	return clampf(float(NEEDS.get(light, 14)) - (FIRST + stop - time), -MOST, MOST) if by_hand else 0.0


## Where the two stand so that the picture is as light as the world, with the aperture as wide as it goes for that.
static func settle(light: String) -> void:
	var needs: int = NEEDS.get(light, 14)
	stop = clampi(needs - FIRST, 0 if needs < 10 else 1, STOPS.size() - 1)
	time = clampi(FIRST + stop - needs, 0, TIMES.size() - 1)


static func seconds() -> float:
	return 1.0 / float(TIMES[time]) if by_hand else 0.0


## How large a far point of light becomes, as a part of the height of the picture.
static func blur_of(mm: float, number: float, at: float) -> float:
	return minf(mm * LONG / 1000000.0 / (number * maxf(at, 1.0) * FILM / 1000.0), SOFTEST)


## What belongs to a picture besides where it was taken from, or {} when it is as plain as ever. `high` is its height a metre away.
func now(high: float, light: String) -> Dictionary:
	var mm := length_of(high)
	var blur := 0.0
	if sharp_at > 0.0 and (by_hand or lens == "long"):
		blur = blur_of(mm, float(STOPS[stop if by_hand else USUAL]), sharp_at)
	var off := off_by(light)
	if blur < 0.0008 and off == 0.0 and seconds() == 0.0:
		return {}
	return {"at": sharp_at, "blur": blur, "light": off, "for": seconds()}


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
