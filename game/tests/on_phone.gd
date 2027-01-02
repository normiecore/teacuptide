class_name OnPhone
extends SceneTree
## Plays our_visit_test.gd and our_radio_test.gd inside the finished app on an Android phone, by way of the real server and with
## the phone's own locks. scripts/export-android.sh puts it in the app in place of the game with PLAYS=1, and
## scripts/try-friends-in-emulator.sh starts it, once for each.

const PLAYS := ["our_visit_test", "our_radio_test"]
const DONE := "user://on_phone.txt"  ## How many of them have begun. An app that is opened again can't be told which one to play.


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false  # A pretend phone draws one picture a second, and the friends would be late for everything.
	var begun := FileAccess.get_file_as_string(DONE).to_int()
	if begun >= PLAYS.size():
		begun = 0
	FileAccess.open(DONE, FileAccess.WRITE).store_string(str(begun + 1))
	OS.set_environment("OUR_SERVER", str(ProjectSettings.get_setting("shellbound/friends_server")))
	print("On this phone: %s, %s, locks %s" % [PLAYS[begun], OS.get_environment("OUR_SERVER"), Engine.has_singleton("AndroidLink")])
	Cover.unseen = true
	Sixteen.needed = false  # A pretend phone has no account with an age.
	Counts.asks = false  # A phone is asked once whether we may count, over everything else. counts_test.gd has that page.
	(load("res://tests/together_test.gd") as Script).aloud = true
	root.add_child(Pulse.new())
	set_script.call_deferred(load("res://tests/%s.gd" % PLAYS[begun]))
	call_deferred("_initialize")


## Draws only when something in the game waits for a picture. Says now and then how fast it goes, to tell a slow computer
## from a game that waits.
class Pulse extends Node:
	var _frames := 0
	var _since := Time.get_ticks_msec()

	func _init() -> void:
		process_mode = PROCESS_MODE_ALWAYS

	func _process(_dt: float) -> void:
		_frames += 1
		if RenderingServer.frame_post_draw.has_connections() or RenderingServer.frame_pre_draw.has_connections():
			RenderingServer.force_draw(false)
		var took := Time.get_ticks_msec() - _since
		if took > 30000:
			print("On this phone: %.1f frames a second" % (_frames * 1000.0 / took))
			_frames = 0
			_since += took
