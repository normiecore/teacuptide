class_name FitName
extends RefCounted
## Whether a name somebody typed may be shown to somebody else. Asked on the phone that sends it and again on the one that
## gets it, because the other phone can't be taken at its word. It can't catch everything, so a name can be reported too.
## Somebody's own name matters as much as a rude one: tests/fit_name_test.gd has a list of names that must stay fit.
## The letters are only turned into ours to look at them here. The name itself stays as it was typed.

const ENDINGS := ["", "s", "er", "ers", "ing"]
const TITLES := ["st", "mr", "mrs", "ms", "dr", "jr", "sr"]
const PLACES := [".com", ".net", ".org", " dot com", " dot net", " dot org", " dot co", "gmail", "hotmail", " at yahoo", " at outlook", " at icloud"]
## The nought of every script that counts in tens.
const NOUGHTS := [0x30, 0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0, 0x1810, 0x245F, 0x2080, 0xFF10,
	0x1D7CE, 0x1D7D8, 0x1D7E2, 0x1D7EC, 0x1D7F6]
## First and last of what takes up no room or shows nothing by itself.
const UNSEEN := [[0xAD, 0xAD], [0x61C, 0x61C], [0x115F, 0x1160], [0x17B4, 0x17B5], [0x180B, 0x180F], [0x2000, 0x200F], [0x2028, 0x202F], [0x205F, 0x206F], [0x2800, 0x2800], [0x3000, 0x3000], [0x3164, 0x3164],
	[0xE000, 0xF8FF], [0xFE00, 0xFE0F], [0xFEFF, 0xFEFF], [0xFFA0, 0xFFA0], [0xFFF0, 0xFFFD], [0xE0000, 0x10FFFF]]
## And of marks that stand over or under the letter before them.
const MARKS := [[0x300, 0x36F], [0x483, 0x489], [0x591, 0x5BD], [0x610, 0x61A], [0x64B, 0x65F], [0xE31, 0xE31], [0xE34, 0xE3A], [0xE47, 0xE4E], [0xEB1, 0xEB1], [0xEB4, 0xEBC],
	[0xEC8, 0xECE], [0x1AB0, 0x1AFF], [0x1DC0, 0x1DFF], [0x20D0, 0x20FF], [0xFE20, 0xFE2F]]
const LINE := 120  ## Letters in what somebody writes to a friend.
const FIGURES := ["zero", "oh", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
const MOST_DIGITS := 5  ## In a row, in what somebody writes. A phone number has more.
## A link written so that it doesn't look like one: an ending after the word dot, a place people are sent to with its ending or a
## stroke, and the beginnings. An ending that is a word as well stays out ("dot me"), and so does "com" alone, which is Portuguese for "with".
const ROUNDABOUT := "\\b(dot|d0t|punkt|punto|ponto)[\\s)\\]]+(com|net|org|io|gg|ly|xyz|app|link|tv|co|uk|au|de|info|biz|ru|shop|site|online|club|live|dev)\\b" \
	+ "|\\b(discord|youtube|insta|instagram|tiktok|snapchat|facebook|whatsapp|telegram|twitch|roblox|reddit|twitter|onlyfans|google|bit|tinyurl)\\W*(com|gg|tv|ly)\\b|\\byoutu\\W+be\\b" \
	+ "|\\b(discord|youtube|insta|instagram|tiktok|snapchat|facebook|whatsapp|telegram|twitch|roblox|reddit|t me|wa me)\\s*(/|slash\\b)" \
	+ "|\\b(com|gg|net|org|io|ly)\\s*(/|slash\\b)|[.\u2022\u00b7]\\s*com\\s*$|\\bh(xx|\\*\\*)ps?\\b|\\bw\\W+w\\W+w\\b"
const MOST_MARKS := 3  ## On one letter. Every language has enough with that.

static var _roundabout := RegEx.create_from_string(ROUNDABOUT)
static var _rude: Dictionary = _read()
static var _known := {}  ## What was asked lately, because a name on the screen is asked for again and again.


static func _read() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/not_names.json"))
	var letters := {}
	for ours: String in data.letters:
		for letter: String in data.letters[ours]:
			letters[letter] = ours
	var inside: Array = data.inside.map(_turned)
	var parts := {}  # The same with an ending, for a word in pieces.
	for word: String in inside:
		for ending: String in ENDINGS:
			parts[word + ending] = true
	return {"said_fine": data.said_fine.map(_turned), "said_never": data.said_never.map(func(r: String) -> String: return " ".join(Array(r.split(" ")).map(_turned))), "inside": inside, "whole": data.whole.map(_turned), "parts": parts, "good": data.good, "pairs": data.good_pairs, "letters": letters}


static func _turned(word: String) -> String:
	var out := ""
	for letter: String in word:
		out += String.chr((letter.unicode_at(0) - 97 + 13) % 26 + 97)
	return out


## The same for something somebody has written to a friend: one line, and nothing that means something in our words.
static func tidy_line(typed: Variant) -> String:
	if not typed is String:
		return ""
	var out := ""
	for letter: String in typed.left(LINE * 4).replace("\n", " ").replace("\t", " "):
		var code := letter.unicode_at(0)
		if code == 0x200D or code >= 0x20 and code != 0x7F and not (code >= 0x80 and code < 0xA0) and not (code >= 0x2028 and code <= 0x202E) and not (code >= 0x2060 and code <= 0x206F):
			out += letter
	return out.strip_edges().left(LINE).strip_edges()


## Whether a friend may be shown it. In a sentence more words are harmless than in a name, and a number may be long if it
## counts something. It can't catch everything, so a line can be reported, and nobody has to read anybody.
static func can_be_said(text: String) -> bool:
	if text == "" or text != tidy_line(text) or is_blank(text) or _has_tower(text) or _leads_away(text):
		return false
	var words := _words(_without_marks(text))
	var run := " " + " ".join(words) + " "
	if _rude.said_never.any(func(r: String) -> bool: return " " + r + " " in run):
		return false
	for w: String in words:
		if w not in _rude.said_fine and _is_rude(w):
			return false
	return not _is_spelled_out(words)


## Without the marks a word ends with: in a name one of them may stand for a letter.
static func _without_marks(text: String) -> String:
	return " ".join(Array(text.split(" ", false)).map(func(w: String) -> String: return w.rstrip("!|")))


static func _has_tower(text: String) -> bool:
	var marks := 0
	for letter: String in text:
		marks = marks + 1 if _is_in(letter.unicode_at(0), MARKS) else 0
		if marks > MOST_MARKS:
			return true
	return false


## A web page, an address, somebody's name elsewhere, or a phone number, in figures or in words.
static func _leads_away(text: String) -> bool:
	var plain := " ".join(_plain(text).split(" ", false))
	if "@" in plain or "://" in plain or "http" in plain or (" " + plain).contains(" www") or PLACES.any(func(p: String) -> bool: return p in plain):
		return true
	if _roundabout.search(plain):
		return true
	for i in plain.length():
		if plain[i] == "." and not _is_short_for(plain, i) and not (plain[i - 1].is_valid_int() and plain[i + 1].is_valid_int()):
			return true
	var digits := 0
	for word: String in _plain_words(plain):
		if word in FIGURES:
			digits += 1
		elif word.is_valid_int():
			digits += word.length()
		else:
			digits = 0
		if digits > MOST_DIGITS:
			return true
	return false


static func _plain_words(plain: String) -> PackedStringArray:
	var out := ""
	for letter: String in plain:
		out += " " if letter in " -.,()+/_*:;" else letter
	return out.split(" ", false)


## A rude word with a gap after each letter. Whole words side by side are left alone: a sentence is full of them.
static func _is_spelled_out(words: PackedStringArray) -> bool:
	var run := ""
	for w: String in Array(words) + ["  "]:
		if w.length() == 1:
			run += w
			continue
		if run.length() > 2 and _is_rude(run):
			return true
		run = ""
	return false


static func is_fit(name: String) -> bool:
	if name == "" or name != Friends.tidy_call(name):
		return false
	if not _known.has(name):
		if _known.size() > 200:
			_known.clear()
		_known[name] = can_be_seen(name) and not _is_address(name) and not _is_rude(name)
	return _known[name]


## Whether there is a letter or a picture in it, and no letter with a tower on it.
static func can_be_seen(name: String) -> bool:
	var seen := false
	var marks := 0
	for letter: String in name:
		var code := letter.unicode_at(0)
		if _is_in(code, UNSEEN):
			continue
		marks = marks + 1 if _is_in(code, MARKS) else 0
		if marks > MOST_MARKS:
			return false
		seen = seen or marks == 0 and _digit(code) < 0 and (letter.to_upper() != letter.to_lower() or code > 0x2FF and not (code >= 0x2010 and code < 0x205F) and code not in [0x3001, 0x3002])
	return seen


## Whether nothing at all would show of it.
static func is_blank(name: String) -> bool:
	return _plain(name).strip_edges() == ""


static func _is_in(code: int, ranges: Array) -> bool:
	return ranges.any(func(r: Array) -> bool: return code >= r[0] and code <= r[1])


static func _digit(code: int) -> int:
	for nought: int in NOUGHTS:
		if code >= nought and code < nought + 10:
			return code - nought
	return -1


## Small letters without marks, in plain writing.
static func _plain(name: String) -> String:
	var out := ""
	for letter: String in name:
		var code := letter.unicode_at(0)
		if _is_in(code, MARKS):
			continue
		if code >= 0x2000 and code <= 0x200A or code == 0x3000 or code == 0xA0 or code == 0x202F:
			out += " "
		elif _is_in(code, UNSEEN):
			continue
		elif _digit(code) >= 0:
			out += str(_digit(code))
		elif code in [0x3002, 0xFF61, 0x2024]:
			out += "."
		elif code > 0xFF00 and code < 0xFF5F:
			out += String.chr(code - 0xFEE0)
		elif code >= 0x1D400 and code < 0x1D6A4:
			out += String.chr(97 + (code - 0x1D400) % 26)
		elif code >= 0x24B6 and code < 0x24EA:
			out += String.chr(97 + (code - 0x24B6) % 26)
		elif code >= 0x1F130 and code < 0x1F18A and (code - 0x1F130) % 32 < 26:
			out += String.chr(97 + (code - 0x1F130) % 32)
		else:
			out += letter
	return out.to_lower()


## Something to find a person by outside the game: a web page, an email address or a phone number.
static func _is_address(name: String) -> bool:
	var plain := " ".join(_plain(name).split(" ", false))
	if "@" in plain or "/" in plain or "http" in plain or (" " + plain).contains(" www") or PLACES.any(func(p: String) -> bool: return p in plain):
		return true
	var digits := 0
	for i in plain.length():
		digits += int(plain[i].is_valid_int())
		if plain[i] == "." and not _is_short_for(plain, i):
			return true
		if plain[i] == "#":
			var number := plain.substr(i + 1).get_slice(" ", 0)  # "#1 Dad" is nobody's address.
			if number.length() > 2 or not number.is_valid_int():
				return true
	return digits > 4


## Whether a dot is at the end of a word, or belongs to an initial or a title: "J.R.", "St.John", "Anna.L".
static func _is_short_for(plain: String, dot: int) -> bool:
	var before := plain.left(dot).replace(".", " ").split(" ")[-1]
	var after := plain.substr(dot + 1).replace(".", " ").split(" ")[0]
	return before.length() < 2 or after.length() < 2 or before in TITLES


static func _is_rude(name: String) -> bool:
	var words := _words(name)
	for w: String in words:
		var rest := w
		for good: String in _rude.good:
			rest = rest.replace(good, " ")
		for each: String in [rest, _once(rest)]:  # Also with letters drawn out.
			if _rude.inside.any(func(r: String) -> bool: return r in each):
				return true
		if rest == w and (w in _rude.whole or _once(w) in _rude.whole or w.trim_suffix("s") in _rude.whole):
			return true
	return _is_rude_in_pieces(words)


## Only our own letters, a word at a time.
static func _words(name: String) -> PackedStringArray:
	var out := PackedStringArray([""])
	for letter: String in name:
		var as_: String = _rude.letters.get(letter, "")  # A capital can look like something else than its small one.
		if as_ == "":
			for small: String in _plain(letter):
				as_ = _rude.letters.get(small, small)
		if as_.length() == 1 and as_ >= "a" and as_ <= "z":
			out[-1] += as_
		elif not (_is_in(letter.unicode_at(0), MARKS) or _plain(letter) == "") and out[-1] != "":
			out.append("")
	if out[-1] == "":
		out.remove_at(out.size() - 1)
	return out


## A word with gaps in it. The pieces have to make up all of it, because across the gap in "Rowan K" there is always
## something to be found. A shorter word has to be spelled out, or have a piece in it that nobody can say.
static func _is_rude_in_pieces(words: PackedStringArray) -> bool:
	for i in words.size():
		var run := words[i]
		var spelled := run.length() == 1
		var unsaid := _is_unsaid(run)
		for j in range(i + 1, words.size()):
			run += words[j]
			if run.length() > 24:
				break
			spelled = spelled and words[j].length() == 1
			unsaid = unsaid or _is_unsaid(words[j])
			if " ".join(words.slice(i, j + 1)) in _rude.pairs:
				continue
			if _rude.parts.has(run) or _rude.parts.has(_once(run)) or (spelled or unsaid) and (run in _rude.whole or _once(run) in _rude.whole):
				return true
	return false


static func _is_unsaid(piece: String) -> bool:
	return piece.length() > 1 and piece != "ng" and not ["a", "e", "i", "o", "u", "y"].any(func(v: String) -> bool: return v in piece)


## Every letter that stands twice or more in a row, once.
static func _once(word: String) -> String:
	var out := ""
	for letter: String in word:
		if not out.ends_with(letter):
			out += letter
	return out
