extends "res://tests/faults.gd"
## A phone with several homes on it, for faults_homes_test.gd and faults_deleted_test.gd. Each home has a number that only goes up
## as it is played, so an older copy in its place, or a mix of two, is seen.

const Phone := preload("res://tests/backup_test.gd")
const DAY := 86400

var cloud := {}
var best := {}  ## Home to the highest number it was ever saved with, and has to have still.
var number := 0


func a_home(id: String) -> Dictionary:
	var s := Homes.early()
	s.save_id = id
	s.crab.name = id
	s.bag.materials.stone = 0
	s.last_seen_utc = GameClock.time() - 60.0
	return s


## The home that is open is played a little, so it can be told from every copy before.
func play() -> void:
	number += 1
	sim.state.bag.materials.stone = number
	sim.dirty = true
	best[str(sim.state.save_id)] = number


func stone(state: Dictionary) -> int:
	return int(state.get("bag", {}).get("materials", {}).get("stone", 0))


## A phone with nothing on it but these homes, the last of them open.
func fresh_phone(ids: Array, with_icloud := false) -> void:
	main.save_file.kept()
	sweep()
	cloud.clear()
	best.clear()
	if main.backup.apple:
		main.backup.apple.free()
		main.backup.apple = null
	main.backup._before = {}
	main.backup._on_purpose = false
	main.backup.copies = HomeCopies.new()
	main.backup._looked = false
	if with_icloud:
		var apple := Phone.Pretend.new()
		apple.cloud = cloud
		main.backup.apple = apple
		main.backup.add_child(apple)
		apple.happened.connect(main.backup._on_apple)
		FileAccess.open(notes(), FileAccess.WRITE).store_string('{"on": true}')
	for id: String in ids:
		if id != ids[0]:
			GameClock._test_start += 5.0  # Nobody leaves two homes in the same second, and then either of them could be the last.
			main.save()
			main.backup.put_by()
		main.save_file.erase()
		main.save_file.write(a_home(id))
		reopen(false)
		play()
		main.save()


func notes() -> String:
	return path.get_basename() + "_backup.json"


func sweep() -> void:
	for folder: String in [path.get_basename() + "_spares", path.get_basename() + "_kept"]:
		for file in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
			DirAccess.remove_absolute(folder + "/" + file)
	for file: String in [path, path + ".last", path + ".new", notes(), notes() + ".new"]:
		DirAccess.remove_absolute(file)


## The game is ended where it stands, and started again from what is on the phone.
func reopen(settle := true) -> void:
	main.save_file.kept()
	main.save_file = SaveFile.new(path)
	main.backup.copies = HomeCopies.new()
	main.backup._before = {}
	main.backup._on_purpose = false
	main.backup._looked = false
	main.swap_home(0.0)
	sim = main.sim
	main._close_for = 0.0
	if settle:
		await process_frame
		await process_frame


## Everything the player can open, and the home that is open: home to the highest number.
func reachable() -> Dictionary:
	var out := {}
	var states := [sim.state]
	for copy: Dictionary in main.backup.homes():
		var state := HomeCopies.open(copy)
		check(str(state.get("save_id", copy.home)) == copy.home and (state.is_empty() or state.crab.name == copy.crab), "a home in the list is the one it says")
		states.append(state)
	for state: Dictionary in states:
		if not state.is_empty():
			var id := str(state.save_id)
			out[id] = maxi(out.get(id, -1), stone(state))
	return out


func none_lost(when: String) -> bool:
	var there := reachable()
	var good := true
	for id: String in best:
		if there.get(id, -1) < best[id]:
			good = false
			check(false, "%s: %s is there as it was at %d, not %d" % [when, id, there.get(id, -1), best[id]])
	return good


func entry(id: String, at_number := -1) -> Dictionary:
	for copy: Dictionary in main.backup.homes():
		if copy.home == id and (at_number < 0 or stone(HomeCopies.open(copy)) == at_number):
			return copy
	return {}


func go_to(copy: Dictionary) -> void:
	main.backup.take(copy)
	sim = main.sim
	main._close_for = 0.0
	main.hud.close()


func a_week_goes_by() -> void:
	for i in 9:
		GameClock._test_start += DAY
		await wait(1.2)
		play()
		main.save()
		main.backup.put_away()
		await wait(0.3)
	GameClock._test_start -= 9 * DAY
