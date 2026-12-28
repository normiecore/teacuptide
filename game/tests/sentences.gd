extends RefCounted
## Finds what is wrong with a finished sentence: a gap that was never filled, "a arbour", "1 things", "at The Green Pool".
## Used by the tests that walk everything the game can say, so words added later are read as well.

const WRONG := {
	"[{}]|%[sd]": "a gap was not filled",
	"  ": "two spaces",
	"[—–]": "a dash",
	"(?i)shellbound": "the old name",
	"\\bnull\\b|Covered crate": "something the game does not know",
	"\\b[Aa] (?!one\\b|us)[aeiouAEIOU]": "a where it should be an",
	"\\b[Aa]n [^aeiouhAEIOUH]": "an where it should be a",
	"\\b(?i:a|an|that(?! needs)|this|another) (?!few )(?:(?!the\\b)[\\w'-]+ )*(?<!of )(steps|boots|lanterns|greens|cakes|dungarees)\\b": "one of what is many",
	"\\b(?i:some) [\\w' -]*(tree|palm)\\b": "some of what is one",
	"\\bis some [\\w -]*(cakes|bananas|greens|sweets|chips|fritters|skewers|chews|jellies|parcels)\\b": "is before what is many",
	"\\b(flowers|berries|greens|roots|limes|cones|sprigs|bananas)\\b.*\\b(eats|puts|holds) it\\b(?! all)": "it for what is many",
	"\\b1 (?!of |more |is |was |to |%)[a-z]+s\\b|\\b1 [\\w ]+ are\\b": "one of what is many",
	"\\b(\\d+) of (the )?\\1\\b": "all of it, told as if some were missing",
	"\\b0 (?!of \\d)[a-z]": "none of something",
	"\\b(was|were|saved|planted|made) (\\d+ (January|February|March|April|May|June|July|August|September|October|November|December)|[A-Z]\\w+day)\\b": "a day without its on",
	"[a-z][.?!] [a-z]": "a small letter to begin a sentence",
	"(?i)\\b(?!knock )(\\w+) \\1\\b": "a word twice",
	"[a-z,] The (?!Chairs)": "a large letter inside a sentence",
	" (?!\\.\\.\\.)[,.?!]|[,.?!][,.?!](?<!\\.\\.)": "a stray stop",
}

## Phrases that say nothing, or have been said about too many things. Nobody may use the first, and only somebody who talks may
## use the second: a river that is "in no hurry" tells nobody anything about that river.
const ADVERTISING := {
	"(?i)\\b(nestled|tapestry|testament to|serene|tranquil|magical|enchant(ed|ing)|unforgettable|awaits|delightful|bustling|embark|unwind|heartwarming|whimsical|cosy (haven|corner|nook)|little moments|whispers of)\\b": "a word out of an advertisement",
	"(?i)\\b(isn't|aren't|wasn't) (just|merely) an?\\b|\\b(not|more than) just an?\\b": "what it is more than, where what it is would do",
	"(?i), which is the (whole )?(point|idea|thing)\\b": "a tag that explains the joke",
}
const WORN := {
	"(?i)\\bno (hurry|rush)\\b|\\bwhenever suits\\b": "no hurry, where nobody was hurrying",
	"(?i)\\bchanged its mind\\b|\\bthought it over\\b": "a thing that makes up its mind",
	"(?i)\\b(has|have|to have) noticed( you)?[.!?]": "a thing that has noticed",
	"(?i)\\bopinions\\b": "a thing with opinions",
	"(?i)\\bpolitely\\b|\\bgood manners\\b": "a thing with manners",
	"(?i), which is an honour\\b": "a tag that explains the joke",
	"(?i)\\bseems? to (like|mind|know|think)\\b": "seems to, where it does or it doesn't",
}

static var _rules := {}


## What is wrong with a sentence, or "". `name` is what somebody has called their crab, which may be anything at all.
## A few words on a button or in a list need no stop at the end: `whole` is false for those.
static func flaw(text: String, name := "", whole := true) -> String:
	if name != "":
		text = text.replace(name.left(1).to_upper() + name.substr(1), "Biscuit").replace(name, "Biscuit")
	for line: String in text.split("\n"):
		for rule: String in WRONG:
			if _rule(rule).search(line):
				return WRONG[rule]
	if text.strip_edges() != text or text == "":
		return "nothing, or space round the outside"
	if text.left(1) != text.left(1).to_upper():
		return "a small letter to begin with"
	if whole and text.right(1) not in [".", "?", "!"]:
		return "no stop at the end"
	return ""


## Which worn phrase is in it, or "". `talks` is for what somebody says aloud, who may be in no hurry.
static func worn(text: String, talks := false) -> String:
	for rules: Dictionary in ([ADVERTISING] if talks else [ADVERTISING, WORN]):
		for rule: String in rules:
			if _rule(rule).search(text):
				return rules[rule]
	return ""


static func _rule(rule: String) -> RegEx:
	if not _rules.has(rule):
		_rules[rule] = RegEx.create_from_string(rule)
	return _rules[rule]
