class_name Privacy
extends RefCounted
## The privacy page in Settings. Its words are in data/privacy.json, and only what this build can do is said: `when` names
## the switch a paragraph belongs to, so turning friends or home copies on brings its words along. `server` is whether friends meet by our own server: with false a
## paragraph is there only while they meet by Apple's, and one like it with true takes its place. What the game does with
## anybody's information must never change without this file, and the policy on the store page says the same.


## What is counted, for whoever is asked about it: the very words of the policy.
static func about_counts() -> String:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/privacy.json"))
	return GameName.put_in(words.parts.filter(func(p: Dictionary) -> bool: return p.get("counts", false))[0].text)


## `homes` is whether Settings > Homes is there.
static func pieces(homes: bool) -> Array:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/privacy.json"))
	var is_on := {"homes": homes, "friends": Friends.on(), "visits": Visits.on(), "no_visits": not Visits.on(), "chat": Chat.on(), "visits_no_chat": Visits.on() and not Chat.on(), "visits_chat": Visits.on() and Chat.on(), "testing": ProjectSettings.get_setting("shellbound/test_version", false)}
	var phone := "Android" if OS.get_name() == "Android" else "iPhone"  # `phone` in a paragraph: only there.
	var all := [["Privacy", 26], ["Last updated " + words.updated, 13]]
	for part: Dictionary in words.parts:
		if part.get("phone", phone) == phone and is_on.get(part.get("when", ""), true) and part.get("server", OurLink.is_on()) == OurLink.is_on():
			if part.has("title"):
				all.append([part.title, 20])
			all.append([GameName.put_in(part.text), 15])
	return all
