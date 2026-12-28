class_name BenchJobs
extends RefCounted
## What can be done at the workbench: the kinds along the top, and under them the jobs of the kind that is open. Every page that
## opens at the bench has the same rows, so that somebody can go from any job to any other. Three of the jobs have a page of
## their own: "find" (play/cleaning.gd), "flowers" (play/flower_bench.gd) and "plate" (play/pastimes/mending.gd). The rest are
## core/workshop.gd, on play/making.gd.
##
## Another page at the bench: give its job a name and a kind here, put it in the list in play/home/craft.gd, and open it there.

const NAMES := {"feeder": "A feeder", "channel": "A channel", "shelter": "A shelter", "lamp": "A lamp", "bell": "A bell", "glasshouse": "A glasshouse", "soap": "Soap",
	"find": "Clean a find", "find_clean": "Mend a find", "plate": "Mend a plate", "flowers": "Arrange flowers"}
const KINDS := {"garden": ["feeder", "channel", "shelter", "glasshouse"], "house": ["lamp", "bell", "soap"], "flowers": ["flowers"], "mending": ["find", "plate"]}
const CALLED := {"garden": "Garden", "house": "House", "flowers": "Arrange flowers", "mending": "Mending"}
const LEAST := 92.0  ## How wide a job is when there are many, at the usual size of words.
const MOST := 170.0
const HIGH := 44.0

static var _bold: Font
var ids := []
var clean := false  ## What came out of the sea has been rubbed clean, so it is to be mended now.
var shadow := "":  ## One that can't be done yet. It lies there as a shadow, and a touch says what opens it.
	set(id):
		shadow = id
		_name_kinds()
var kind := ""  ## The one that is open.
var _chips := Chips.new()
var _along := 0.0  ## How far the jobs have been pulled along.


func _init(of: Array, is_clean := false) -> void:
	ids = of
	clean = is_clean
	_name_kinds()


func _name_kinds() -> void:
	_chips.all = KINDS.keys().filter(func(k: String) -> bool: return not _in(k).is_empty()).map(func(k: String) -> Dictionary:
		return {"id": k, "name": CALLED[k], "dim": _in(k) == [shadow], "doing": k == "flowers"})
	if kind == "" and not _chips.all.is_empty():
		kind = _chips.all[0].id


func _in(of: String) -> Array:
	return KINDS[of].filter(func(job: String) -> bool: return job in ids)


## The jobs that are on show now.
func shown() -> Array:
	return _in(kind) if kind != "" else []


## Height of the rows together. With one kind there is nothing to choose, and flowers are a kind with one job.
func high() -> float:
	return (Chips.high() if _chips.all.size() > 1 else 0.0) + (HIGH if kind != "flowers" else 0.0)


func _kinds_box(row: Rect2) -> Rect2:
	return Rect2(row.position, Vector2(row.size.x, Chips.high() if _chips.all.size() > 1 else 0.0))


func _each(row: Rect2) -> float:
	return clampf(row.size.x / maxi(1, shown().size()), LEAST * maxf(1.0, Paper.text), MOST)


## Where the `i`th of all the jobs lies, or nothing while another kind is open.
func box(i: int, row: Rect2) -> Rect2:
	var n := shown().find(ids[i]) if i >= 0 and i < ids.size() else -1
	if n < 0 or kind == "flowers":
		return Rect2()
	return Rect2(Vector2(row.position.x + _each(row) * n - _along, row.end.y - HIGH), Vector2(_each(row), HIGH)).grow_individual(-3, 0, -3, 0)


## Where a kind lies.
func kind_box(of: String, row: Rect2) -> Rect2:
	_chips.box = _kinds_box(row)
	return _chips.box_of(_chips.all.find_custom(func(k: Dictionary) -> bool: return k.id == of))


## The job a finger is on, or "". A kind stands for the first of its jobs.
func at(point: Vector2, row: Rect2) -> String:
	_chips.box = _kinds_box(row)
	var on := _chips.at(point)
	if on >= 0:
		return _in(_chips.all[on].id)[0] if _chips.all[on].id != kind else ""
	for i in ids.size():
		if box(i, row).has_point(point):
			return ids[i]
	return ""


## Pulls along whichever of the rows the finger came down on.
func slide(by: float, row: Rect2, from: Vector2) -> void:
	if _kinds_box(row).has_point(from):
		_chips.by(-by)
	else:
		_along = clampf(_along - by, 0.0, maxf(0.0, shown().size() * _each(row) - row.size.x))


## Opens the kind that this job is of.
func open(job: String) -> void:
	for k: String in KINDS:
		if job in KINDS[k] and k != kind:
			kind = k
			_along = 0.0


## And slides along until it can be seen, with the one after it, so that it is seen that there are more.
func bring(job: String, row: Rect2) -> void:
	open(job)
	_chips.box = _kinds_box(row)
	_chips.on = kind
	_chips.show()
	var i := shown().find(job)
	var all := shown().size() * _each(row)
	_along = clampf(_along, minf((i + 1.6) * _each(row), all) - row.size.x, maxf(0.0, (i - 0.6) * _each(row))) if all > row.size.x else 0.0


## `top` is where the rim of the tray is.
func draw(on: Control, row: Rect2, chosen: String, top: float) -> void:
	if _chips.all.size() > 1:
		_chips.box = _kinds_box(row)
		_chips.on = kind
		_chips.draw(on, top)
	for i in ids.size():
		var there := box(i, row)
		if there.size.x > 0.0 and there.end.x > 0.0 and there.position.x < on.size.x:
			Tray.well(on, there, ids[i] == chosen, false, 0.45 if ids[i] == shadow else 1.0)
			word(on, NAMES["find_clean" if clean and ids[i] == "find" else ids[i]], there, 18, Color(Tray.RIM, 0.62) if ids[i] == shadow else Tray.RIM)


## Words in the middle of a box, a little smaller where they would run over its sides.
static func word(on: CanvasItem, text: String, box_: Rect2, large: float, color: Color) -> void:
	if _bold == null:
		_bold = Paper.font("Alegreya", 700)
	var font := _bold
	var points := Paper.pt(large)
	while points > 11 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box_.size.x - 6.0:
		points -= 1
	on.draw_string(font, Vector2(box_.position.x, box_.get_center().y + points * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, box_.size.x, points, color)
