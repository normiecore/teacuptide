class_name SatchelFind
extends RefCounted
## Looks through what a player has and knows, by name or by an everyday word for it: mud finds clay. The words are in
## data/words.json, "find". Nothing is found here that they haven't come across.

const MOST := 24  ## More than this, and it is quicker to write another letter.


## Those of `all` ({name, id, tags}) that what was written fits, the best first. Otherwise they stay in the order they came in.
static func among(all: Array, written: String, also: Dictionary) -> Array:
	var wanted := _words(written)
	if wanted.is_empty():
		return []
	var found := []
	for i in all.size():
		var worth := _worth(all[i], wanted, also)
		if worth > 0:
			found.append([worth, i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	return found.slice(0, MOST).map(func(f: Array) -> Dictionary: return all[f[1]])


## 0 if any of the words fits nothing about it. A word from its name is worth more than another word for it.
static func _worth(one: Dictionary, wanted: Array, also: Dictionary) -> int:
	var called := _words(one.name)
	var besides := _words(also.get(one.id, ""))
	for tag: String in one.get("tags", []):
		besides.append_array(_words(also.get("tag:" + tag, "")))
	var least := 9
	for word: String in wanted:
		var worth := 0
		for i in called.size():
			if called[i].begins_with(word):
				worth = maxi(worth, (4 if i == 0 else 3) + int(called[i] == word))
		if worth == 0 and besides.any(func(b: String) -> bool: return b.begins_with(word)):
			worth = 1 + int(word in besides)
		if worth == 0:
			return 0
		least = mini(least, worth)
	return least


## Small letters, one word at a time, without what most names end in when there are several.
static func _words(text: String) -> Array:
	var plain := text.to_lower().replace("'", "").replace("’", "")
	for mark: String in ["-", ",", ".", ":", "?", "!"]:
		plain = plain.replace(mark, " ")
	return Array(plain.split(" ", false)).map(func(w: String) -> String: return w.trim_suffix("s") if w.length() > 3 and not w.ends_with("ss") else w)
