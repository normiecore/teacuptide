class_name KnownPlay
extends Node
## For whoever comes back after some days: the page of everybody they know (ui/neighbour_book.gd), and a word from Nipper about
## where they had got to. The rules are in core/known.gd.

const LONG := 3.0 * 86400.0  ## Away for this long, and people forget where they were.
const LONGER := 21.0 * 86400.0  ## And after this long, who everybody was.
const SEVERAL := 3  ## With this many to remember, Nipper mentions the page, once.

var game: Node
var page: NeighbourBook
var seek: Seeking  ## The way to any of them,
var find: Finding  ## and to an animal or a small crab that lives here.


func _init(main: Node) -> void:
	game = main
	seek = Seeking.new(main)
	find = Finding.new(main)


func is_ready() -> bool:
	return not game.together.away.on() and Known.how_many(game.sim) > 0


func open_page() -> void:
	game.sim.mark_seen("neighbours")
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	page = NeighbourBook.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(game.satchel.shelf(), "neighbours")


## What Nipper adds to his hello after a long time away, or "". Never how long it was.
func reminder() -> String:
	var sim: Sim = game.sim
	if sim.away_for < LONG or not sim.seen("made"):
		return ""
	var said: Dictionary = game.words.known
	var out: String = said.moving if sim.is_walking() else (said.at as String).format({"place": sim.content.place_in(sim.state.crab.place)})
	var task := Known.unfinished(sim, game.words)
	if not task.is_empty():
		var line: String = said.middle if not Known.is_news(task) else said.news_home if task.place == Tasks.HOME else said.news_ice if Known.is_on_ice(sim, task) else said.news
		out += " " + line.format({"what": Known.with_kind(task, game.words), "place": sim.content.place_in(task.place) if sim.content.places.has(task.place) else ""})
	return out


## And where to look if the names have gone. Said once, and again after a very long time.
func names() -> String:
	var sim: Sim = game.sim
	if sim.away_for >= LONG and not Story.so_far(sim).is_empty():  # That page has the people as well.
		return game.words.story.offer
	if sim.away_for < LONG or sim.seen("neighbours") and sim.away_for < LONGER or Known.how_many(sim) < SEVERAL:
		return ""
	sim.mark_seen("neighbours")
	return game.words.known.names
