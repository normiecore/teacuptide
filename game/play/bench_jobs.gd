class_name BenchJobs
extends RefCounted
## The row of jobs over a workbench page, which slides along where they don't all fit. Every page that opens at the bench has
## the same one, so that somebody can go from any job to any other. Three of the jobs have a page of their own:
## "find" (play/cleaning.gd), "flowers" (play/flower_bench.gd) and "plate" (play/pastimes/mending.gd). The rest are core/workshop.gd, on play/making.gd.
##
## Another page at the bench: give its job a name here, put it in the list in play/home/craft.gd, and open it there.

const NAMES := {"feeder": "A feeder", "channel": "A channel", "shelter": "A shelter", "lamp": "A lamp", "bell": "A bell", "glasshouse": "A glasshouse", "soap": "Soap",
	"find": "Clean a find", "find_clean": "Mend a find", "plate": "Mend a plate", "flowers": "Flowers"}
const EACH := 118.0  ## How wide one is, when they don't all fit.
const HIGH := 44.0

static var _bold: Font
var ids := []
var clean := false  ## What came out of the sea has been rubbed clean, so it is to be mended now.
var shadow := ""  ## One that can't be done yet. It lies there as a shadow, and a touch says what opens it.
var _along := 0.0  ## How far they have been pulled along.


func _init(of: Array, is_clean := false) -> void:
	ids = of
	clean = is_clean


func box(i: int, row: Rect2) -> Rect2:
	var each := minf(EACH, 270.0 if ids.size() < 3 else INF)
	return Rect2(row.position + Vector2(each * i - _along, 0), Vector2(each, HIGH)).grow_individual(-3, 0, -3, 0)


## The job a finger is on, or "".
func at(point: Vector2, row: Rect2) -> String:
	for i in ids.size():
		if box(i, row).has_point(point):
			return ids[i]
	return ""


func slide(by: float, row: Rect2) -> void:
	_along = clampf(_along - by, 0.0, maxf(0.0, ids.size() * EACH - row.size.x))


## Slides along until this one can be seen, and the one after it, so that it is seen that there are more.
func bring(job: String, row: Rect2) -> void:
	var i := ids.find(job)
	_along = clampf(_along, minf((i + 1.6) * EACH, ids.size() * EACH) - row.size.x, maxf(0.0, (i - 0.6) * EACH)) if ids.size() * EACH > row.size.x else 0.0


func draw(on: Control, row: Rect2, chosen: String) -> void:
	for i in ids.size():
		var there := box(i, row)
		if there.end.x > 0.0 and there.position.x < on.size.x:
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
