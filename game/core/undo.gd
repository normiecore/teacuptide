class_name BuildUndo
extends RefCounted
## Going back over what was drawn with the Build button, one stroke at a time. Each step keeps only what that stroke changed:
## the squares, and what it took from the satchel or handed back. So whatever else has happened since, such as plants that
## grew or something that was given, stays. A step that no longer fits the garden is refused as a whole and nothing changes,
## which is why nothing can be lost or come twice. It is never saved. Things that were moved together, put away or arranged as
## in a kept layout are steps too, worked out in core/layouts.gd. Those have `things`, or `layouts` for the list as it was.

const MOST := 30  ## Steps.

## `with` on a step means that it and the one before it were one touch, and go back together.
var _steps: Array[Dictionary] = []  ## {was: {uid: square before, or {}}, now: {uid: square after, or {}}, materials: {id: what comes back}, gone: [], come: []}
var _home: Dictionary = {}  ## The home they belong to.


static func _is_drawn(item: Dictionary) -> bool:
	return item.id in Groundwork.PIECES or House.is_house(item) or Groundwork.is_surface(item.id) or item.id in [Land.BOARDS, Land.LAWN]


## How everything that can be drawn is now. To be asked for before a stroke, and handed to `keep` after it.
static func look(sim: Sim) -> Dictionary:
	var squares := {}
	for item: Dictionary in sim.state.home.items:
		if _is_drawn(item):
			squares[int(item.uid)] = item.duplicate(true)
	return {"squares": squares, "materials": sim.state.bag.materials.duplicate(), "stored": sim.state.bag.stored_items.duplicate(true)}


func keep(sim: Sim, before: Dictionary) -> void:
	_belongs(sim)
	var after := look(sim)
	var step := {"was": {}, "now": {}, "materials": {}, "gone": _without(before.stored, after.stored), "come": _without(after.stored, before.stored)}
	for uid: int in before.squares.merged(after.squares):
		var was: Dictionary = before.squares.get(uid, {})
		var now: Dictionary = after.squares.get(uid, {})
		if was != now:
			step.was[uid] = was
			step.now[uid] = now
	if step.was.is_empty():
		return
	for id: String in before.materials.merged(after.materials):
		var back := int(before.materials.get(id, 0)) - int(after.materials.get(id, 0))
		if back != 0:
			step.materials[id] = back
	_steps.append(step)
	if _steps.size() > MOST:
		_steps.pop_front()


## The last two steps were one touch.
func join() -> void:
	if _steps.size() > 1:
		_steps[-1].with = true


## The last step belongs to the one before it, and comes back after that.
func join_before() -> void:
	if _steps.size() > 1 and not _steps[-2].get("with", false):
		_steps.append(_steps.pop_at(-2))
		_steps[-1].with = true


## Whether the one before the last goes back with it.
func is_joined(sim: Sim) -> bool:
	return can(sim) and _steps[-1].get("with", false) and _steps.size() > 1


## A step that core/layouts.gd made.
func add(sim: Sim, step: Dictionary) -> void:
	_belongs(sim)
	_steps.append(step)
	if _steps.size() > MOST:
		_steps.pop_front()


## The one that would be taken back next, or {}.
func last(sim: Sim) -> Dictionary:
	return _steps[-1] if can(sim) else {}


## Whether this very step is the one that would be taken back next.
func is_last(sim: Sim, step: Dictionary) -> bool:
	return can(sim) and is_same(_steps[-1], step)


## Whether the last step is one of those, and not something drawn.
func is_of_things(sim: Sim) -> bool:
	return can(sim) and (_steps[-1].has("things") or _steps[-1].has("layouts"))


## Takes that one back. False if it no longer can, and then the ones before it are forgotten too.
func things_back(sim: Sim, now: float, emptied := Callable()) -> bool:
	var step: Dictionary = _steps.pop_back()
	if step.has("layouts"):
		sim.state.layouts[step.where] = step.layouts
		sim.dirty = true
		return true
	if Layouts.undo(sim, step, now, emptied):
		return true
	_steps.clear()
	return false


## Whether the last step raised or lowered ground, or painted the shell (play/shell_tools.gd).
func is_of_shell(sim: Sim) -> bool:
	return can(sim) and _steps[-1].has("shell")


## Takes that one back. False if the shell isn't as it left it, and then the ones before it are forgotten too.
func shell_back(sim: Sim) -> bool:
	var step: Dictionary = _steps.pop_back()
	if sim.state.shell.hash() != step.shell_now.hash():
		_steps.clear()
		return false
	sim.state.shell = step.shell.duplicate(true)
	sim.dirty = true
	return true


func can(sim: Sim) -> bool:
	_belongs(sim)
	return not _steps.is_empty()


func _belongs(sim: Sim) -> void:
	if not is_same(_home, sim.state.home):
		_home = sim.state.home
		_steps.clear()


## Takes the last step back. Returns the tiles that changed, or none if it no longer can, and then forgets the steps, because
## the ones before it can't be reached either.
func back(sim: Sim) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not can(sim):
		return out
	var step: Dictionary = _steps.pop_back()
	var trial := Sim.new(sim.content, 1)
	trial.state = sim.state.duplicate(true)
	var fits := _apply(trial, step) and _still_stands(sim, trial, step)
	_forget()
	if not fits:
		_steps.clear()
		return out
	_apply(sim, step)
	_forget()
	sim.dirty = true
	for squares: Dictionary in [step.was, step.now]:
		for uid: int in squares:
			if not squares[uid].is_empty() and Sim.tile_of(squares[uid]) not in out:
				out.append(Sim.tile_of(squares[uid]))
	return out


static func _forget() -> void:
	Land.forget()
	House.forget()
	Groundwork._known_of = []


## False, perhaps halfway through, if something isn't as the step left it. That is why it is tried on a copy first.
static func _apply(sim: Sim, step: Dictionary) -> bool:
	var items: Array = sim.state.home.items
	for uid: int in step.now:
		var i := items.find_custom(func(t: Dictionary) -> bool: return int(t.uid) == uid)
		if (items[i] if i >= 0 else {}) != step.now[uid]:
			return false
		if i >= 0:
			items.remove_at(i)
	for uid: int in step.was:
		if not step.was[uid].is_empty():  # In the order they came in, because a home is read in that order.
			var i := items.find_custom(func(t: Dictionary) -> bool: return int(t.uid) > uid)
			items.insert(i if i >= 0 else items.size(), step.was[uid].duplicate(true))
	var purse: Dictionary = sim.state.bag.materials
	for id: String in step.materials:
		purse[id] = int(purse.get(id, 0)) + int(step.materials[id])
		if purse[id] < 0:  # What was handed back has been used.
			return false
	var stored: Array = sim.state.bag.stored_items
	for thing: Dictionary in step.come:
		var i := stored.rfind(thing)
		if i < 0:
			return false
		stored.remove_at(i)
	stored.append_array(step.gone.duplicate(true))
	return true


## Whether everything that stood well before still would.
static func _still_stands(sim: Sim, trial: Sim, step: Dictionary) -> bool:
	_forget()
	var stood: Array = sim.state.home.items.filter(_stands.bind(sim)).map(func(t: Dictionary) -> int: return int(t.uid))
	stood.append_array(sim.state.home.plants.filter(_stands.bind(sim)).map(func(t: Dictionary) -> int: return int(t.uid)))
	var astray: Array = House.with_stairs_astray(sim).reduce(func(all: Array, f: Array) -> Array: return all + f, [])
	_forget()
	if House.with_stairs_astray(trial).any(func(f: Array) -> bool: return not f.any(func(t: Vector2i) -> bool: return t in astray)):
		return false
	if Land.map(trial).size() > maxi(Land.MOST, Land.map(sim).size()) or House.map(trial).size() > maxi(Grown.houses(sim.state.home.terraces), House.map(sim).size()):
		return false
	for level: String in trial.state.home.terraces:  # No square of boards is left hanging by itself.
		var laid := {}
		for tile: Vector2i in Land.map(trial):
			if Land.level_at(trial, tile) == level:
				laid[tile] = true
		if not Land.cut_off(level, laid).is_empty():
			return false
	return (trial.state.home.items + trial.state.home.plants).all(func(t: Dictionary) -> bool:
		return int(t.uid) not in stood and not step.was.has(int(t.uid)) or _stands(t, trial))


static func _stands(thing: Dictionary, sim: Sim) -> bool:
	if thing.has("stage"):
		return sim.can_plant(Sim.tile_of(thing), int(thing.uid), thing.id)
	return sim.can_place(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0)), int(thing.uid))


## What is in one list and not in the other. Two may be just alike, and then each counts.
static func _without(all: Array, others: Array) -> Array:
	var left := others.duplicate()
	var out := []
	for thing: Dictionary in all:
		var i := left.find(thing)
		if i >= 0:
			left.remove_at(i)
		else:
			out.append(thing)
	return out
