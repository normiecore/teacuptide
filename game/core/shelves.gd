class_name Shelves
extends RefCounted
## The kinds of things in a satchel, for finding one quickly: in the satchel itself, and wherever else what somebody owns is
## laid out. Materials come first, because people look at how much they have the most often. It works on any list of dictionaries with a `kind`, and touches nothing else about them.

const ALL := "all"
const RECENT := "recent"  ## What came in or was used last. Only the player's own satchel knows that. See core/recent.gd.
const MATERIALS := "material"
const ORDER := [["material", "Materials", ["material", "wool"]], ["dish", "Food", ["dish"]], ["plants", "Plants", ["seed", "potted"]], ["gift", "Picked", ["gift", "food"]], ["stored", "To place", ["stored", "thing"]],
	["keepsake", "Keepsakes", ["keepsake"]],
	["recipe", "Recipes", ["recipe", "new"]], ["pattern", "Patterns", ["pattern", "shadow"]], ["yarn", "Wool", ["raw", "ball"]], ["begun", "Begun", ["begun"]], ["clothes", "Clothes", ["garment", "lend", "scarf", "blanket"]], ["sew", "To sew", ["sew"]], ["dye", "Dyes", ["dye"]]]  ## These only lie on a tray laid out for a job.


## Which of them a thing belongs to, or "" for what is only found among everything, such as somebody's parcel.
static func of(kind: String) -> String:
	for each: Array in ORDER:
		if kind in each[2]:
			return each[0]
	return ""


## Those with something in them, in order, as [{id, name}]. All comes first, and is there if there is anything at all.
static func there(lines: Array) -> Array:
	var out := []
	var has := {}
	for line: Dictionary in lines:
		has[of(line.kind)] = true
	if not lines.is_empty():
		out.append({"id": ALL, "name": "All"})
	for each: Array in ORDER:
		if has.has(each[0]):
			out.append({"id": each[0], "name": each[1]})
	return out


## The lines that belong to one of them.
static func on(shelf: String, lines: Array) -> Array:
	return lines.duplicate() if shelf in ["", ALL] else lines.filter(func(line: Dictionary) -> bool: return of(line.kind) == shelf)


## The same kinds with Materials among them, also when there are none: what is lacking can be looked up there.
static func with_materials(all: Array) -> Array:
	if all.is_empty() or all.any(func(c: Dictionary) -> bool: return c.id == MATERIALS):
		return all
	var out := all.duplicate()
	out.insert(all.find_custom(func(c: Dictionary) -> bool: return c.id not in [ALL, RECENT]) if all.size() > 1 and all[-1].id not in [ALL, RECENT] else all.size(), {"id": MATERIALS, "name": "Materials"})
	return out
