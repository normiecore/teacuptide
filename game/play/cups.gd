class_name CupPlay
extends Node
## The tea dresser at home. Cups that turned up while nobody was here are mentioned once, and touching the dresser opens
## it. The rules are in core/cups.gd and the page in ui/cup_page.gd.

var game: Node
var page: CupPage
var _turned_up := []


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.sim.happened.connect(func(kind: String, id: String) -> void:
		if kind == "cup" and not Cups.all()[id].has("from"):  # Whoever hands over their own says so themselves.
			_turned_up.append(id))


## On opening the game, and on coming back to it.
func begin() -> void:
	var fresh := _turned_up.duplicate()
	_turned_up.clear()
	if fresh.is_empty():
		return
	var said: Dictionary = game.words.cups
	if game.sim.state.cups_utc.size() > fresh.size():
		var late: bool = Cups.is_late(game.sim, fresh[-1], game.clock.now())
		game.nipper.sometime(said.another_late if late else said.another)
	else:
		game.nipper.later(said.first if fresh.size() == 1 else said.first_few)


## One cup, or the whole dresser.
func open_page(id := "") -> void:
	game.sim.mark_seen("dresser")
	game.hud.close()
	game.sound.effect("clay", 1.3, 0.6)
	page = CupPage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	if id != "":
		page.show_one(id)
