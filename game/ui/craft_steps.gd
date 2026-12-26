class_name CraftSteps
extends RefCounted
## How what is still to be learnt in a craft lies on its tray, the same for every craft: the next few things as shadows of
## themselves, and under the nearest how much more there is to do until it opens. A touch on any of them says so in words.
##
## A step is {id, kind, opens}: how much has to have been done, in whatever the craft counts, such as rows of knitting or pots
## off the wheel. The craft keeps its own list and its own sum. Its question mark is `help` on the tray (ui/cloth.gd).

const KIND := "shadow"


## Those of `steps` that `done` doesn't open yet, the nearest first.
static func ahead(steps: Array, done: int, most := 3) -> Array:
	var out := steps.filter(func(s: Dictionary) -> bool: return int(s.opens) > done)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.opens) < int(b.opens))
	return out.slice(0, most)


## Lays them on the tray. `picture` takes a step and gives its shadow. `under` is what stands under the nearest, with {n}.
static func lay(cloth: Cloth, steps: Array, done: int, picture: Callable, under: String) -> void:
	for step: Dictionary in ahead(steps, done):
		var first: bool = cloth.things.is_empty() or cloth.things[-1].kind != KIND
		cloth.things.append({"kind": KIND, "id": step.id, "picture": picture.call(step), "name": "", "under": under.format({"n": int(step.opens) - done}) if first else ""})


## What a touch on one of them says. `line` has {n}.
static func tell(steps: Array, done: int, id: String, line: String) -> String:
	for step: Dictionary in steps:
		if step.id == id:
			return line.format({"n": maxi(0, int(step.opens) - done)})
	return ""
