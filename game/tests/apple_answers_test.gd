extends SceneTree
## What a real iPhone writes when it means yes. On 26 December the game took only `true`, the iPhone wrote 1, and the
## finished app closed at "Let friends visit". Pretend phones in other tests say `true`, so none of them noticed.
##   scripts/test.py apple_answers

const LOCK := '{"e":"crafted","id":"%s","ok":%s,"open":"a","shut":"b"}'

var failures := 0


class Phone extends Apple:
	var yes := "1"

	func ask(_what: String, with := {}) -> bool:
		get_tree().create_timer(0.05).timeout.connect(func() -> void: hear(LOCK % [with.get("id", ""), yes]))
		return true


func _initialize() -> void:
	var phone := Phone.new()
	var letters := Letters.new()
	root.add_child(phone)
	root.add_child(letters)
	await process_frame
	letters.attach(phone)
	for yes: String in ["1", "true"]:
		phone.yes = yes
		var lock: Variant = await letters.new_lock()
		check(lock is Dictionary and lock.get("shut") == "b", "a lock with ok %s is one: %s" % [yes, lock])
	for no: String in ["0", "false", "null"]:
		phone.yes = no
		var lock: Variant = await letters.new_lock()
		check(lock is Dictionary and lock.is_empty(), "a lock with ok %s is none: %s" % [no, lock])
	var heard := []
	phone.happened.connect(func(e: Dictionary) -> void: heard.append(e))
	phone.hear('{"e":"signed_in","id":"me","allowed":1,"personal":1,"most":4}')
	check(is_same(heard[-1].allowed, true) and is_same(heard[-1].personal, true) and heard[-1].most == 4.0, "whoever may write to friends may: %s" % heard[-1])
	phone.hear('{"e":"phone","saving":0,"charging":1,"text":1.2,"battery":1.0}')
	check(is_same(heard[-1].saving, false) and is_same(heard[-1].charging, true) and heard[-1].battery == 1.0, "a number stays a number: %s" % heard[-1])
	phone.hear("nonsense")
	check(heard.size() == 2, "nonsense is nothing")
	_read_source()
	print("Apple answers test: ", "passed" if failures == 0 else "%d failed" % failures)
	quit(mini(failures, 1))


## @(a == b) is 1 in Objective-C, not true.
func _read_source() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../native/apple_link/apple.m").simplify_path()
	var text := FileAccess.get_file_as_string(path)
	check(text.length() > 10000, "the iPhone's side can be read")
	var find := RegEx.create_from_string("@\\([^\\n]*?(!|==|&&|\\|\\||[<>])")
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("//"):
			continue
		for part: String in line.split("@\""):  # One answer at a time.
			check(find.search(part) == null, "a yes or no goes through yes(): " + line.strip_edges())


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAILED: ", what)
