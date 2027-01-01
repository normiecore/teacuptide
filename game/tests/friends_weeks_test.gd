extends "res://tests/friends_months.gd"
## Two weeks and a half of three homes whose players are friends, one of them an older home: see friends_months.gd. The line
## is worse than it ever is, so that a short time meets most of what can go wrong. Then two weeks in which one of them goes
## back and forth between two homes of their own.
##   godot --headless --path game -s res://tests/friends_weeks_test.gd


func _initialize() -> void:
	OS.add_logger(ear)
	Visits.switched_on = true
	Friends.switched_on = true
	rough = true
	together(2, 3, 18, ["res://tests/homes/20261225.1436.json"])
	hops = true
	together(3, 3, 14, [])
	finish()
