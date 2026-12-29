class_name Letters
extends Node
## Carries copies of homes and notes to and from Apple's public iCloud database, one at a time. A record can be read by
## anyone who knows its name and changed only by whoever made it. With no signal, no iCloud or no iPhone every answer is
## {}, and whoever asked tries again another time.

const PATIENCE := 25.0  ## Seconds before no answer counts as none.
const SIGNED_OUT := 9  ## CloudKit's word for a phone without iCloud (CKError.notAuthenticated). It can still read.
const NOT_YOURS := 10  ## CloudKit's word for a record somebody else made (CKError.permissionFailure).
const NOT_THERE := 11  ## And for one that isn't there (CKError.unknownItem).

signal strayed(id: String)  ## Something arrived in iCloud after everybody had stopped waiting for it.
signal _answered

var apple: Node
var trouble := 0  ## Why the last thing written didn't arrive: SIGNED_OUT, or 1 for anything else. 0 when it did.
var silent := false  ## Whether nothing at all came back for the last thing asked, not even a no.
var patience := PATIENCE  ## A test has less.
var first_place := 0  ## Where to start looking for an empty place by a friend's door: Apple.first_place.
var two_rows := false  ## Whether some start further on, so that my own door has two rows of places to look at.
var _asking := []  ## [what, id] of what is on its way.
var _answer := {}
var _time := 0.0
var _left := 0.0
var _crafts := 0  ## How many times a lock was asked for.
var _crafted := {}  ## What came of those that somebody still waits for.


func attach(to: Node) -> void:
	apple = to
	if apple:
		apple.happened.connect(_on_apple)
		two_rows = apple is Apple and apple.ours != null
		first_place = apple.first_place() if two_rows else 0


## {found, text, saved}, and `ours` where friends/apple.gd knows it.
func read(id: String) -> Dictionary:
	return await _ask("visit", {"id": id})


## {done} or {taken} when the name belongs to somebody else.
func write(id: String, text: String) -> Dictionary:
	return await _ask("publish", {"id": id, "text": text})


## A bell at a friend's: friends/bells.gd. `n` is different each time, or iCloud would see nothing new.
func ring(id: String, to: String, n: int) -> Dictionary:
	return await _ask("ring", {"id": id, "to": to, "n": n})


func remove(id: String) -> Dictionary:
	return await _ask("unpublish", {"id": id})


## A new pair, {open, shut}. The phone does these three by itself, so they don't wait for iCloud. {} if it can't.
func new_lock() -> Dictionary:
	return await _craft("new_lock", {})


## The text as only whoever has the other half of `shut` can read it, or "".
func lock(text: String, shut: String) -> String:
	return str((await _craft("lock", {"text": text, "shut": shut})).get("text", ""))


func unlock(text: String, open: String) -> String:
	return str((await _craft("unlock", {"text": text, "open": open})).get("text", ""))


func _craft(what: String, with: Dictionary) -> Dictionary:
	if apple == null or not is_inside_tree():
		return {}
	_crafts += 1
	var id := "craft-%d" % _crafts
	_crafted[id] = {}
	with.id = id
	var until := _time + patience
	if apple.ask(what, with):
		while _crafted[id].is_empty() and _time < until and is_inside_tree():
			await get_tree().process_frame
	var out: Dictionary = _crafted[id]
	_crafted.erase(id)
	return out if Friends.yes(out.get("ok")) else {}


func _ask(what: String, with: Dictionary) -> Dictionary:
	while not _asking.is_empty():
		await _answered
	if apple == null or not is_inside_tree():
		return {}
	_asking = [what, with.id]
	_answer = {}
	_left = patience
	if apple.ask(what, with):
		while _answer.is_empty() and _left > 0.0 and is_inside_tree():
			await get_tree().process_frame
	var out := _answer
	silent = out.is_empty()
	if what == "publish":
		trouble = 0 if out.has("done") or out.has("taken") else (SIGNED_OUT if out.get("failed") == SIGNED_OUT else 1)
	_asking = []
	_answered.emit()
	return out if not out.has("failed") else {}


func _process(dt: float) -> void:
	_time += dt
	_left -= dt


func _on_apple(event: Dictionary) -> void:
	if event.get("e") == "crafted":
		if _crafted.has(event.get("id")):
			_crafted[event.id] = event
		return
	if _asking.is_empty() or event.get("id") != _asking[1]:
		if event.get("e") == "published":
			strayed.emit(str(event.get("id")))
		return
	match [event.get("e"), _asking[0]]:
		["visited", "visit"]:
			_answer = {"found": Friends.yes(event.get("found")), "text": str(event.get("text", "")), "saved": float(event.get("saved", 0.0))}
			if event.has("ours"):
				_answer.ours = event.ours
		["published", "publish"], ["published", "ring"], ["unpublished", "unpublish"]:
			_answer = {"done": true}
		["cloud_failed", _]:
			if event.get("about") == _asking[0]:
				var code := int(event.get("code", 0))
				_answer = {"taken": true} if code == NOT_YOURS else ({"done": true} if code == NOT_THERE and _asking[0] == "unpublish" else {"failed": code})
