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
	OS.set_environment("OUR_SERVER", str(ProjectSettings.get_setting_with_override("shellbound/friends_server")))
	print("On this phone: %s, %s, locks %s" % [PLAYS[begun], OS.get_environment("OUR_SERVER"), Engine.has_singleton("AndroidLink")])
	set_script.call_deferred(load("res://tests/%s.gd" % PLAYS[begun]))
	call_deferred("_initialize")
