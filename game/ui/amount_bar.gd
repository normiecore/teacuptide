class_name AmountBar
extends RefCounted
## A slider for how many of something: one end, a line, a knob, and how many there are at the other end. Of a large stack the
## low numbers take more of the line, so that five of three hundred can be chosen too. What is thrown away out of the satchel
## (play/hold_menu.gd) and what is packed at the storehouse (play/yard_page.gd) are chosen with the same one.

const MANY := 40  ## From here on the low end is finer.
const ROOM := 44.0  ## Beside the line for the first number, and for the knob.


## Where the knob stands for so many, from 0 to 1.
static func share(n: int, least: int, most: int) -> float:
	var k := clampf((n - least) / maxf(1.0, most - least), 0.0, 1.0)
	return sqrt(k) if most > MANY else k


## How many a finger there means. `line` is the two ends of it, from left to right.
static func pick(x: float, line: Vector2, least: int, most: int) -> int:
	var k := clampf((x - line.x) / maxf(1.0, line.y - line.x), 0.0, 1.0)
	return least + roundi((most - least) * (k * k if most > MANY else k))


## The two ends of the line in a space that wide.
static func line_in(from: float, to: float, most: int) -> Vector2:
	return Vector2(from + ROOM, to - 26.0 - 9.0 * str(most).length())


static func draw(on: CanvasItem, font: Font, line: Vector2, y: float, n: int, least: int, most: int) -> void:
	var knob := Vector2(lerpf(line.x, line.y, share(n, least, most)), y)
	on.draw_line(Vector2(line.x, y), Vector2(line.y, y), Tray.WELL, 8.0, true)
	on.draw_line(Vector2(line.x, y), knob, Cloth.THREAD, 8.0, true)
	Glyphs.disc(on, knob, 15.0)
	on.draw_string(font, Vector2(line.x - 36.0, y + 6.0), str(least), HORIZONTAL_ALIGNMENT_CENTER, 22.0, 17, Cloth.CREAM)
	on.draw_string(font, Vector2(line.y + 16.0, y + 6.0), str(most), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Cloth.CREAM)
