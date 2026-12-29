extends RefCounted
## A pretend iCloud for tests with whole games, where only whoever made a record can change it, and one phone's way to it.

const PretendLock := preload("res://tests/pretend_lock.gd")


class Records extends Node:
	var records := {}  ## Name to {by, text, saved}
	var down := false
	var why := 3  ## CloudKit's number for what is wrong while it is down.
	var on_way := []
	var clock: Callable
	var phones := []  ## Every Cloud, for the notifications that iCloud sends.

	func _process(dt: float) -> void:
		for m: Array in on_way.duplicate():
			m[0] -= dt
			if m[0] <= 0.0:
				on_way.erase(m)
				if is_instance_valid(m[1]):
					m[1].happened.emit(m[2])


class Cloud extends "res://tests/together_test.gd".Pretend:
	var shelf: Records
	var account := ""  ## Whose Apple Account it is, if another phone has the same.
	var said := ""  ## What was last put in the share sheet.
	static var has_bells := false  ## bells_test.gd plays with notifications. The others are not asked about them.
	var may := false  ## Whether the player lets the game show notifications, and whether the iPhone has asked.
	var asked_may := false
	var says_may := true  ## What they answer when it does.
	var bells := []  ## What iCloud was asked to tell this phone of.
	var told := []  ## [kind, text] of every notification.

	func by() -> String:
		return account if account != "" else who

	func ask(what: String, with := {}) -> bool:
		if what == "share":
			said = with.text
		if what in ["new_lock", "lock", "unlock"]:
			shelf.on_way.append([0.05, self, PretendLock.answer(what, with)])
			return true
		if self not in shelf.phones:
			shelf.phones.append(self)
		if what in ["bells_look", "bells_ask", "bells_set"]:
			if not has_bells:
				return false
			asked.append(what)
			if what == "bells_ask":
				asked_may = true
				may = says_may
			elif what == "bells_set" and not shelf.down:
				bells = with.all.duplicate(true)
			shelf.on_way.append([0.1, self, {"e": "bells_set", "ok": not shelf.down, "code": shelf.why} if what == "bells_set" else {"e": "bells_may", "may": may, "asked": asked_may}])
			return true
		if what not in ["publish", "visit", "unpublish", "ring"]:
			return super(what, with)
		asked.append(what)
		var id: String = with.id
		var had: Dictionary = shelf.records.get(id, {})
		var e := {}
		if shelf.down:
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 3}
		elif what == "visit":
			e = {"e": "visited", "id": id, "found": not had.is_empty(), "text": had.get("text", ""), "saved": had.get("saved", 0.0)}
		elif not had.is_empty() and had.by != by():
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 10}
		elif what == "ring":
			shelf.records[id] = {"by": by(), "text": "", "to": with.to, "n": with.n, "saved": shelf.clock.call()}
			for phone: Cloud in shelf.phones.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.by() != by() and c.may):
				for bell: Dictionary in phone.bells.filter(func(b: Dictionary) -> bool: return b.to == with.to):
					phone.told.append([bell.kind, bell.text])
			e = {"e": "published", "id": id}
		elif what == "publish":
			shelf.records[id] = {"by": by(), "text": with.text, "saved": shelf.clock.call()}
			e = {"e": "published", "id": id}
		else:
			shelf.records.erase(id)
			e = {"e": "unpublished", "id": id}
		shelf.on_way.append([0.15, self, e])
		return true
