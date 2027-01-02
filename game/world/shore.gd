class_name Shore
extends Node3D
## One landing: a 16 by 16 tile diorama. In its own space +z is out to sea, where the crab waits.
## A layout is drawn in rows from inland to the sea. Digits, then letters, are ground height in steps of 0.35 m. Also:
##   ~ water you can't enter   , water up to the ankles   = a walkway over water   ^ blocked ground at the height to its left

const UP_CLOSE := 12.0  ## How much finer than elsewhere the ground is drawn while somebody stands on it.
const SHARED := 6.0  ## The same with friends there, who are drawn as well. Any less, and gaps show along the edges.
const SIZE := 16
## The places written here come first, and those that have a file of their own (world/places.gd) are added to each table.
static var LAYOUTS := Places.with("layout", {
	"long_sand": [
		"5554433333445555",
		"5544433223344555",
		"4443322222233445",
		"4432222222222344",
		"3322111111112233",
		"2221111111111223",
		"2211111111111122",
		"2111111111111112",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"~111111111111111",
		"~~11111111111111",
		"~~~~~~1111111~~~",
		"~~~~~~~~1111~~~~",
	],
	"bay_far": Places.of("bay").layout_far,
	# The rest of the same beach, past the palms at its right end: the columns here come after its last one.
	"far_sand": [
		"5556666677777888",
		"5555566666667778",
		"5544555555566677",
		"4443444444455667",
		"4333333333344556",
		"3222222222233445",
		"2222222222222334",
		"2111111111112223",
		"1111111111111122",
		"1111111111111112",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"~~~~~~~~1111~~~~",
		"~~~~~~~~~~~~~~~~",
	],
	"river_mouth": [
		"5544433~~~334455",
		"5443332~~~233445",
		"4433222~~~222344",
		"4332222~~~222334",
		"3322221~~~122233",
		"3222111~~~112223",
		"2221111~~~111222",
		"2211111===111122",
		"2111111===111112",
		"2111111~~~111111",
		"1111111~~~~11111",
		"111111~~~~~~1111",
		"111111=======111",
		"111111~~~~~~~~11",
		"~1111~~~~~~~~~~1",
		"~~~~~~~~~~~~~~~~",
	],
	# The rest of Grass Shoulder, past its last column: level ground on the top of the headland, for a field.
	"far_shoulder": [
		"5555555555555555",
		"5555555555555555",
		"5555555555555565",
		"5555555555555555",
		"5555555555555555",
		"5555555555555554",
		"5555555555555554",
		"5555555555555544",
		"5555555555555443",
		"4555555555554432",
		"3444444444443321",
		"233333333333221~",
		"~2222222222211~~",
		"~~1222111111~~~~",
		"~~~~111~~~~~~~~~",
		"~~~~~~~~~~~~~~~~",
	],
	# Three terraces cut into the hill behind that, each a step up from the one before, with a cart track up the middle.
	"terraces": [
		"ffffffffffffffff",
		"eeeeeeeeeeeeeeee",
		"eeeeeeeeeeeeeeee",
		"eeeeeeeeeeeeeeee",
		"eeeeeeeedeeeeeee",
		"eeeeeeeeceeeeeee",
		"cbbbbbbbbbbbbbbb",
		"cbbbbbbbbbbbbbbb",
		"cbbbbbbbbbbbbbbb",
		"cbbbbbbbabbbbbbb",
		"cbbbbbbb9bbbbbbb",
		"c888888888888888",
		"c888888888888888",
		"c888888888888888",
		"c888888878888888",
		"c888888868888888",
	],
	"grass_shoulder": [
		"9987766555555556",
		"988766555bbbbb56",
		"887665555bbbbb56",
		"877655555bbbbb56",
		"776655455bbbbb55",
		"776554445bbbbb55",
		"7655444455595555",
		"6554433445575555",
		"5544333344555555",
		"4443322334455554",
		"3332222233444443",
		"1222112223333332",
		"111111112222322~",
		"~1111111111221~~",
		"~~1111111~11~~~~",
		"~~~~1111~~~~~~~~",
	],
	"sounding_caves": [
		"9999999999999999",
		"9992222222222999",
		"992222~~~~222299",
		"992222~~~~~22299",
		"99222~~~~~222299",
		"992222~~~2222299",
		"9922222222222299",
		"9932222922222399",
		"7732222222222377",
		"65322212~2222356",
		"4322211~~~222234",
		"1222111~~1222223",
		"1111111~11111122",
		"~11111~~~111111~",
		"~~1111~~~~1111~~",
		"~~~~~~~~~~~~~~~~",
	],
	"washing_cove": [
		"7776655544556777",
		"7766555444455667",
		"6665544333445566",
		"6655443333344556",
		"5554433222334455",
		"5544332222233445",
		"4443322222223344",
		"4433222222222334",
		"3332221111122233",
		"3322211111112223",
		"2222111111111222",
		"2211111111111122",
		"~111111==1111111",
		"~~~~~~~==~~~~~~~",
		"~~~~~~~==~~~~~~~",
		"~~~~~~~==~~~~~~~",
	],
	# Reached on foot from River Mouth, whose first row carries straight on from the last one here.
	"green_pool": [
		"9999998888999999",
		"9999888888889999",
		"9988~~~~~~~88999",
		"987~~~~~~~~~7899",
		"876~~~~~~~~~~678",
		"76~~~~~~~~~~~567",
		"65~~~~~~~~~~~456",
		"54~~~~~~~~~~~345",
		"443~~~~~~~~~~345",
		"4432~~~~~~~~2334",
		"44322~~~~~~22334",
		"443222~~~~222344",
		"5433222===222344",
		"5443332~~~233445",
		"5544333~~~334455",
		"5544433~~~334455",
	],
	# Reached on foot over the first row of Long Sand: a wide hollow between two lines of dunes.
	"dunes": [
		"9a99887788899aa9",
		"9988877777889999",
		"9887766666778899",
		"8877655555667889",
		"8766544445566788",
		"7655433334455678",
		"6544332223344567",
		"6543322222234567",
		"5443222222233456",
		"5432222222223456",
		"5432222222223456",
		"5443222222233456",
		"5443332222334456",
		"6544333333344556",
		"6554444344445566",
		"5554443334445566",
	],
	# Reached on foot over the low point at the back of the dunes: a sheltered hollow where the ways across the island meet.
	"middle": [
		"eedcbbaaabbcdeee",
		"eedca988889acdee",
		"edcb98777789bcde",
		"dcb9876666789bcd",
		"cb987655556789bc",
		"ba9765555555789b",
		"a98655555555589b",
		"a98655555555555b",
		"a98655555555589b",
		"ba9765555555689b",
		"ba987655556789ab",
		"aa988655566789ab",
		"aa998755556899aa",
		"aa99876566789aaa",
		"9a99886677899aa9",
		"9a99887788899aa9",
	],
	# Reached on foot from the back of Grass Shoulder: rooms and passages inside the hill. The far door comes out in the Middle.
	"burrows": [
		"cccccccccccccccc",
		"cccc555cccc555cc",
		"ccc55555cc55555c",
		"ccc55555cc55555c",
		"ccc55555cc55555c",
		"cccc555cccc555cc",
		"ccccc5cccccc5ccc",
		"ccccc5cccccc5ccc",
		"c555c555555c555c",
		"c55555555555555c",
		"c555c555555c555c",
		"ccccc555555ccccc",
		"cccccc5555cccccc",
		"cc55555555cccccc",
		"cc66555555cccccc",
		"cc77cccccccccccc",
	],
})
## Places further in, walked to from a landing. They share its grid: their tiles are the rows above its first one.
## One may lie behind another. Doors that lead somewhere that is not the next place along are in core/ways.gd.
static var INLAND := Places.inland({"river_mouth": "green_pool", "long_sand": "dunes", "dunes": "middle", "grass_shoulder": "burrows"})
static var OUTER := Places.with("behind", {"green_pool": "river_mouth", "dunes": "long_sand", "middle": "dunes", "burrows": "grass_shoulder"})
## The rest of a beach that is longer than one grid. It isn't a place of its own: what lies there, who is there and what is
## kept all belong to the beach, whose tiles go on past its last column.
const ASIDE := {"long_sand": "far_sand", "grass_shoulder": "far_shoulder", "bay": "bay_far"}
const BESIDE := {"far_sand": "long_sand", "far_shoulder": "grass_shoulder", "bay_far": "bay"}
const UP := {"far_shoulder": "terraces"}  ## Ground further up the hill behind that. It belongs to the same landing, and nobody has gone anywhere by standing on it.
static var ORIGIN := Places.with("origin", {"far_sand": Vector2i(SIZE, 0), "far_shoulder": Vector2i(SIZE, 0), "bay_far": Vector2i(SIZE, 0), "green_pool": Vector2i(0, -SIZE), "dunes": Vector2i(0, -SIZE), "middle": Vector2i(0, -SIZE * 2), "burrows": Vector2i(0, -SIZE), "terraces": Vector2i(SIZE, -SIZE)})
static var BASE := Places.with("base", {})  ## How many steps higher than its layout says a place lies, for one far up a hill.
const WADE := -0.12  ## The bottom where the water is ankle deep. tools/make_ground.py has the same.
const POOL_AT := 0.30  ## Height of the pool's water.
const POOL_FALLS := 1.12  ## How far it sinks once the frogs have sent it elsewhere (play/pastimes/frogs.gd).
const FALL := Vector3(0, 5.4, -22.4)  ## Where the water comes over.
const BOUGH := Vector3(2.6, 4.45, -15.6)  ## The branch over the pool, where the flying fox hangs.
## Where you step ashore, where things lie, and who is where. What lies loose uses the first of its tiles on the first evening,
## and any of them after that (ShoreLife._spread), so each has to be in plain sight and in reach. Tiles are [across, towards the sea].
static var SPOTS := Places.with("spots", {
	"long_sand": {
		"entry": [10, 13], "pickups": [[4, 11], [8, 9], [12, 12], [6, 6], [13, 8], [3, 8], [10, 5], [9, 14], [7, 12], [2, 11], [11, 7], [13, 6], [1, 6], [18, 9], [28, 9], [23, 13], [20, 6], [24, 12]],
		"patch_wood": [3, 10], "patch_flower": [14, 10], "patch_found": [1, 9], "patch_weed": [2, 13], "patch_boat": [23, 8], "crablets": [11, 10], "secret": [4, 5], "nell": [5, 9],
		"prints_0": [11, 13], "prints_1": [11, 11], "prints_2": [9, 8], "prints_3": [6, 7], "hut": [8, 5], "way_in": [6, 1], "plough": [16, 5], "rack": [16, 12], "deck": [27, 12], "coast": [30, 8], "carts": [0, 9],
	},
	"river_mouth": {
		"entry": [2, 13], "pickups": [[1, 11], [5, 9], [11, 9], [12, 6], [4, 5], [2, 8], [13, 9], [5, 7], [12, 8], [4, 7], [10, 8], [11, 4]],
		"patch_grass": [3, 6], "patch_flower": [3, 9], "patch_found": [6, 10], "tree_frog": [12, 11], "hawk_moths": [12, 7], "bartle": [3, 12], "lamp": [5, 11], "path": [5, 1], "olive": [12, -4],
		"lamp_1": [8, 12], "lamp_2": [9, 12], "lamp_3": [11, 12], "ferry_door": [12, 12], "coast": [0, 8],
	},
	"green_pool": {
		"entry": [5, 15], "pickups": [[3, 10], [12, 10], [3, 12], [13, 11], [8, 12], [5, 12], [10, 12], [11, 14], [2, 15]], "patch_grass": [10, 15], "patch_flower": [13, 12], "patch_found": [3, 14], "secret": [2, 8],
		"water_dragon": [10, 6], "flying_fox": [10, 8], "pool_frogs": [5, 10],
		"frog_1": [11, 10], "frog_2": [5, 11], "frog_3": [10, 11], "frog_4": [4, 10], "steps": [3, 9], "rope": [1, 12],
	},
	"dunes": {
		"entry": [7, 15], "pickups": [[3, 8], [8, 6], [12, 11], [6, 13], [10, 13], [12, 6], [1, 13], [8, 13], [12, 3], [14, 7]], "patch_grass": [11, 13], "patch_flower": [2, 9], "patch_found": [13, 13],
		"plot_1": [6, 11], "plot_2": [10, 11], "plot_3": [4, 9], "plot_4": [12, 9], "plot_5": [6, 7], "plot_6": [10, 7], "way_on": [7, 1], "gate": [4, 2],
	},
	"middle": {
		"entry": [7, 15], "pickups": [[5, 8], [10, 9], [9, 4], [6, 11], [11, 6], [8, 13], [13, 12], [4, 14], [1, 11]], "patch_grass": [5, 10], "patch_flower": [11, 10], "patch_found": [4, 12],
		"burrow": [13, 7], "doris": [12, 8], "seat": [5, 6], "meet_1": [6, 9], "meet_2": [8, 9], "meet_3": [9, 7], "meet_4": [7, 5],
		"rope": [3, 9],
	},
	"burrows": {
		"entry": [3, 15], "pickups": [[8, 10], [2, 9], [5, 3], [3, 3], [5, 9], [7, 12], [5, 5]],
		"far_door": [12, 1], "inner_door": [11, 9], "doris": [8, 8], "bedroom": [2, 8], "pantry": [4, 2], "ninth": [13, 8],
		"dig_1": [4, 13], "dig_2": [3, 8], "dig_3": [6, 1],
	},
	"grass_shoulder": {
		"entry": [6, 13], "pickups": [[3, 12], [8, 11], [4, 9], [12, 10], [6, 7], [2, 9], [10, 12], [9, 8], [13, 8], [6, 10]],
		"patch_grass": [1, 11], "patch_flower": [12, 12], "patch_found": [1, 9],
		"secret": [11, 8], "honeyeater": [3, 6], "bench": [11, 2],
		"vane_1": [5, 8], "vane_2": [10, 10], "vane_3": [12, 9], "front_door": [8, 8], "burrow_door": [3, 0], "round_door": [18, 2],
	},
	"sounding_caves": {
		"entry": [11, 13], "pickups": [[4, 12], [12, 10], [8, 7], [11, 7], [3, 4], [12, 4], [3, 10], [13, 12], [10, 9], [6, 9], [13, 5]],
		"patch_wood": [5, 11], "patch_flower": [14, 11], "patch_found": [5, 13], "patch_rocks": [13, 14], "ines": [12, 9], "stone_1": [9, 6], "stone_2": [11, 5], "stone_3": [11, 2], "marks": [13, 3], "boulder": [4, 8], "penguin": [2, 11], "pearl": [5, 5], "stop": [2, 13],
	},
	"washing_cove": {
		"entry": [7, 14], "pickups": [[3, 11], [11, 11], [6, 9], [9, 7], [12, 10], [2, 10], [6, 10], [2, 8], [8, 4]],
		"patch_wood": [4, 10], "patch_flower": [13, 9], "patch_found": [5, 12], "nell": [10, 9], "nest": [13, 12], "gull": [8, 13], "socks": [6, 8], "line": [8, 7], "cupboard": [11, 5], "way_on": [7, 1],
	},
})
## Tiles where something small can't be seen by somebody coming from the landing: ferns, washing or the hut's hatch stand
## in front. Nothing is left there for them to find.
static var OUT_OF_SIGHT := Places.with("out_of_sight", {"long_sand": [[7, 7], [8, 7]], "river_mouth": [[1, 5]], "grass_shoulder": [[3, 9]], "sounding_caves": [[10, 8]], "washing_cove": [[6, 11], [7, 11]]})
const SECRETS := {"long_sand": "s_teapot", "green_pool": "s_steps", "grass_shoulder": "s_old_shell"}  ## What a touch at the spot called "secret" finds.
## What has a front, and which way that looks. From behind or beside it nobody could tell what they had been brought to.
const FACES := {"grass_shoulder": {"front_door": Vector3(-0.55, 0, 0.835), "secret": Vector3(0, 0, 1)}}
## A lamp hook on a dead tree standing in the water, level with the garden of a crab at rest there.
const HOOK := Vector3(5.2, 11.75, 20.6)
const PLANKS := Vector3(5.45, 9.72, 17.7)  ## The middle of what hangs from the same branch, further in.

const BAGS := Vector2i(3, 11)  ## Everything Bartle has packed, on River Mouth.


var sights: Array = []  ## What looks as if it had a use and has none: [a key of steps.look_at, its foot, its top, its reach]. See tells().
var bits: Array = []  ## Small things that lie about and stay there, for a word about them when touched: [what, where].
static var bare := false  ## Without grass and shells, for tests/fit.gd: those may brush against people.
static var _star_mesh: ArrayMesh
static var raised := {}  ## Stones that stand out of the pool while its water is low: the tile, counted from River Mouth, and its height.
static var pool_down := 0.0  ## How far the water stands below POOL_AT now.
var floats: Node3D  ## What lies on the pool and goes down with it.
var place := ""
var people := {}
var moved := {}  ## Where somebody stands today who has a place of their own, but has left it.
var led := {}  ## Whoever is walked about by somebody else for now, play/beach_company.gd.
var stands := {}  ## Where whoever is passing stands today, for those who have no place of their own.
var animals := {}
var _lying: Node3D  ## Holds them, so that they are drawn as one.
var pickup_nodes: Array[Node3D] = []
var patches := {}  ## What grows back, by the names in core/patches.gd: {node, gift, kind}. The gift is hidden while there is none.
var own_seats := []  ## What the player has put out that an animal could be on, as Haunts.seat gives it, with "own": the spot.
var own_lamps: Array[Vector4] = []  ## Lit lamps they have put out, in this place's own space.
var patch_tiles := {}
var _stands_there: Node3D  ## What is left of those when there is nothing to take, drawn as one.
var berg: Iceberg  ## Run aground at the left end, while it is here.
var _look: Look
## Where something large of play/pastimes/ stands. Taken from the start, so that nothing is put down there first.
static var STANDING := Places.with("standing", {"long_sand": [Vector2i(7, 14), Vector2i(7, 3), Vector2i(8, 3), Vector2i(9, 3), Vector2i(7, 4), Vector2i(8, 4), Vector2i(9, 4)], "grass_shoulder": [Vector2i(4, 10), Vector2i(4, 8), Vector2i(11, 10), Vector2i(13, 9)], "sounding_caves": [Vector2i(2, 13)]})
var _blocked := {}
var laid := {}  ## Tiles where a scene has left something lying (play/scenes.gd).
var in_story := {}  ## The same for what the story has standing there (play/story_play.gd).
var _cleared := []  ## Tiles of trees that are gone. See clear_trees().
var bears := {}  ## Big trees with something to pick, by their names in core/wild_fruit.gd: [the foot its fruit knows, the middle of that].
var bears_on := {}  ## Every tile where a touch means such a tree, and its name.
var _bare := []  ## Those that have been picked. See show_fruit().
var _spread := {}  ## Cloths that lie on it, by the place they are in: see press_under().
var _spread_half := Vector2.ZERO
var _stood := {}  ## What each of them was: [whether nobody could walk there, its name in `kinds`, its `sights`].
var nudged := {}  ## Tiles where people walk a little to one side of the middle, past something that reaches in: the tile, and how far.
var _cut_off := {}  ## Ground with no way to it on foot, such as a ledge behind trees.
var _tall: MeshKit  ## Trees and houses, which sink out of the way when they are in front of the player.
var _trees: MeshInstance3D
var _big := []  ## What the camera looks over: see looks_over.
var _more_trees: MeshInstance3D  ## Those from world/dress.
var leaves: MeshInstance3D  ## What a place has on its trees that throws no shadow of its own.
var _small: MeshInstance3D  ## Shells, grass and flowers. Not drawn from the crab's back, where they are less than a pixel.
var _ring: Node3D
var _contact := Contact.new()
const SMALL := 0.7  ## Metres across: a shell, a stone, a stick.
const FLOWERS_TO := 36.0  ## Metres from the eye.
const SMALL_FROM := 50.0  ## From the crab's back such a thing isn't drawn from so far off. Each would be one more to draw.
var _is_shared := false
var is_far := false  ## Seen from the home on the crab. See set_far().
var details: Array[Node3D] = []  ## See show_details().
var inland: Shore  ## The place further in, if there is one.
var behind: Shore  ## The same while it is not open yet: only drawn, and nobody can go there.
var goes_far := false  ## Every third thing lies further off, once the player knows their way about. Not on the first evening, which is measured out by hand.
var aside: Shore  ## The rest of this beach, if it is a long one. See ASIDE.
var _origin := Vector2i.ZERO
var _fern: Node3D
var _pool: ShaderMaterial
var _rain: MultiMeshInstance3D
var _flies: MultiMeshInstance3D
var _rain_left := 0.0
var _push := 0.0
const REACH := {"log": 0.85, "rock": 0.9, "palm": 3.0, "pandanus": 2.0, "broadleaf": 3.0}  ## How high these reach. Others are about 1.2.
var kinds := {}  ## What stands on a tile, for whoever touches it: a key of steps.look_at in words.json.
var growing := {}  ## Tiles with something planted in a field (world/field.gd). People pass between those plants.
var extras := {}  ## Named parts that Headland and Cove put here and change: nodes, and small numbers.
var life := ShoreLife.new(self)  ## What changes on it.


var decks := {}  ## Tiles with something built over them that people walk on, and how high that is. See world/rack_view.gd.


static func tile_height(at_place: String, tile: Vector2i) -> float:
	if not raised.is_empty() and raised.has(tile) and (at_place == "river_mouth" or at_place == "green_pool"):
		return raised[tile]
	at_place = part_under(at_place, tile)
	tile -= ORIGIN.get(at_place, Vector2i.ZERO)
	if tile.x < 0 or tile.y < 0 or tile.x >= SIZE or tile.y >= SIZE:
		return -4.0
	var c: String = LAYOUTS[at_place][tile.y][tile.x]
	if c == "~":
		return -1.0
	if c == ",":
		return WADE
	return 0.5 if c == "=" else 0.1 + 0.35 * (level_of(c) - 1 + BASE.get(at_place, 0)) + (0.15 if tile.y < 12 or OUTER.has(at_place) or at_place in UP.values() else 0.0)


## The landing in front of a place, or the place itself.
static func landing_of(any_place: String) -> String:
	any_place = BESIDE.get(any_place, any_place)
	while OUTER.has(any_place):
		any_place = OUTER[any_place]
	return any_place


## Which place of those that lie behind one another a row of their shared grid belongs to.
static func part_at(any_place: String, row: int) -> String:
	while INLAND.has(any_place) and row < ORIGIN.get(any_place, Vector2i.ZERO).y:
		any_place = INLAND[any_place]
	while OUTER.has(any_place) and row >= ORIGIN[any_place].y + SIZE:
		any_place = OUTER[any_place]
	return any_place


## The same for a tile, which may also be on the rest of a long beach.
static func part_under(any_place: String, tile: Vector2i) -> String:
	any_place = BESIDE.get(any_place, any_place)
	if tile.x >= SIZE and tile.y < 0 and UP.has(ASIDE.get(landing_of(any_place), "")):
		return UP[ASIDE[landing_of(any_place)]]
	var out := part_at(any_place, tile.y)
	return ASIDE[out] if tile.x >= SIZE and ASIDE.has(out) else out


## How many tiles a landing is across.
static func wide(any_place: String) -> int:
	return SIZE * 2 if ASIDE.has(landing_of(any_place)) else SIZE


## How many places lie behind one.
static func how_deep(any_place: String) -> int:
	var n := 0
	while INLAND.has(any_place):
		any_place = INLAND[any_place]
		n += 1
	return n


static func level_of(c: String) -> int:
	return c.hex_to_int() if c.is_valid_hex_number() else 0 if c < "g" or c > "z" else c.unicode_at(0) - 87


## Whether friends of the player stand here too. See SHARED.
func share(with_friends: bool) -> void:
	if with_friends == _is_shared:
		return
	_is_shared = with_friends
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		if node.lod_bias in [UP_CLOSE, SHARED]:
			node.lod_bias = SHARED if with_friends else UP_CLOSE


## From the crab's back it is part of the distance, and is drawn once and without shadows. What lies further in changes
## along with it. It must never change while somebody walks about, or the light on the ground jumps between two steps.
func set_far(far: bool) -> void:
	is_far = far
	for part: Shore in drawn():
		if part._small:
			part._small.visible = not far
		for tall: Node3D in [part.leaves, part._trees, part._more_trees]:  # Left out while the player looked out to sea: see show_trees.
			if tall:
				tall.visible = true
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		if node.has_meta("shade"):
			node.visible = not far
			continue
		if node.has_meta("pieces"):
			Nature.show_pieces(node, far)
			continue
		if node.layers == 0 or node.has_meta("piece"):  # Something else draws it, such as a Gather.
			continue
		node.layers = 2 if far else 1
		if node.get_aabb().size.length() * node.global_basis.x.length() < SMALL:
			node.visibility_range_end = SMALL_FROM if far else 0.0
		if node is MeshInstance3D and _is_wide(node.mesh):
			node.lod_bias = 1.0 if far else SHARED if _is_shared else UP_CLOSE
		if node.has_meta("only_shadow"):
			node.visible = not far
		elif not node is Contact and not node.has_meta("no_shadow"):
			if node is Animal and not far:
				node.lighten_shadow()  # It says so itself from now on.
				if node.has_meta("no_shadow"):
					continue
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The ground, and what dresses a whole beach in one mesh. The simpler copies of these are only good enough from the crab's
## back (see WIDE in tools/bake.py).
static func _is_wide(mesh: Mesh) -> bool:
	return mesh != null and (mesh.has_meta("heights") or mesh.has_meta("from")) and mesh.get_aabb().get_longest_axis_size() > 12.0


func can_walk(tile: Vector2i) -> bool:
	if berg and Iceberg.has(tile):
		return Iceberg.can_walk(tile)
	if _cut_off.has(tile):
		return false
	for who: String in people:
		if tile == spot(who):
			return false
	if patch_tiles.has(tile) or laid.has(tile) or in_story.has(tile):
		return false
	if aside and tile.x >= SIZE:
		return aside.can_walk(tile)
	if tile.y < _origin.y and INLAND.has(place):
		return inland != null and inland.can_walk(tile)
	if raised.has(tile) and place == "green_pool":
		return true
	if animals.has("tree_frog") and tile == spot("tree_frog") or animals.has("penguin") and tile == spot("penguin"):
		return false
	return tile_height(place, tile) >= WADE and not _blocked.has(tile)


## What stepping over whatever is on a tile counts as (Walker.over), or 0 in the water and where nobody may go.
func step_over(tile: Vector2i) -> int:
	return 12 if not _cut_off.has(tile) and tile.y >= _origin.y and not (aside and tile.x >= SIZE) and tile_height(place, tile) >= WADE else 0


func is_cut_off(tile: Vector2i) -> bool:
	return _cut_off.has(tile)


## Whoever was sent to such ground would go straight through whatever is in between, so nobody is.
func _find_cut_off() -> void:
	_cut_off.clear()
	var reached := {}
	var on_foot := Walker.new(null)
	on_foot._middle = at
	on_foot._open = can_walk
	on_foot.find_path(spot("entry"), {}, {}, reached)
	for x in wide(place):
		for y in range(first_row(), SIZE):
			if not reached.has(Vector2i(x, y)) and can_walk(Vector2i(x, y)):
				_cut_off[Vector2i(x, y)] = true


func _keep_off(tiles: Array) -> void:
	for t: Array in tiles:
		_blocked[Vector2i(t[0], t[1]) + _origin] = true


## Where a small animal goes when somebody's feet are about to land on it.
static func out_of_the_way(spot: Vector3, watcher: Vector3) -> Vector3:
	var gap := Vector2(spot.x - watcher.x, spot.z - watcher.z)
	if absf(spot.y - watcher.y) > 0.5 or gap.length() >= 0.62:
		return spot
	var way := gap.normalized() * 0.62 if gap.length() > 0.01 else Vector2(0.62, 0)
	return Vector3(watcher.x + way.x, spot.y, watcher.z + way.y)


func spot(what: String) -> Vector2i:
	if moved.has(what):
		return moved[what] + _origin
	if stands.has(what):
		return stands[what] + _origin
	if what.begins_with("tree_"):
		return Cuttings.tile_of(what) + _origin
	var t: Array = SPOTS[place][what]
	return Vector2i(t[0], t[1]) + _origin


## The tile the player steps ashore on belongs to the landing, so that is this place, then what lies further in.
func parts() -> Array[Shore]:
	var out: Array[Shore] = [self]
	if inland:
		out.append_array(inland.parts())
	return out


## The same with those that are not open yet, which are only something to look at.
func drawn() -> Array[Shore]:
	var out: Array[Shore] = [self]
	var further := inland if inland else behind
	if further:
		out.append_array(further.drawn())
	if aside:
		out.append(aside)
	return out


## Those whose rocks, trees and small things can be touched.
func grounds() -> Array[Shore]:
	var out := parts()
	if aside:
		out.append(aside)
	return out


## The landing this belongs to.
func landing() -> Shore:
	return (get_parent() as Shore).landing() if OUTER.has(place) or BESIDE.has(place) else self


## The first row that can be walked on, counted on the landing's grid.
func first_row() -> int:
	var own := _origin.y - (SIZE if aside and UP.has(aside.place) else 0)
	return mini(own, inland.first_row()) if inland else own


## Middle of a tile, on the ground, in this landing's space.
func at(tile: Vector2i) -> Vector3:
	if berg and Iceberg.has(tile):
		return Iceberg.at(tile)
	return Vector3(tile.x - 7.5, decks[tile] if decks.has(tile) else tile_height(place, tile), tile.y - 7.5) + nudged.get(tile, Vector3.ZERO)


## `open` is how many of the places behind this one can be gone to. The others are only something to look at.
func build(look: Look, id: String, open := 99) -> void:
	_look = look
	place = id
	_origin = ORIGIN.get(id, Vector2i.ZERO)
	if not OUTER.has(id) and not BESIDE.has(id):  # Further in or along, it is a child of its landing.
		transform = Island.landing(id)
	for tile: Vector2i in STANDING.get(id, []):
		block(tile)
	var m := MeshKit.new(hash(id) % 1000)
	add_child(Ground.draw(id, look))
	if UP.has(id):
		add_child(Ground.draw(UP[id], look))
	_tall = MeshKit.new(hash(id) % 1000 + 1)
	if has_method("_dress_" + id):  # The places from before each had a file of its own.
		call("_dress_" + id, m)
	else:
		_keep_off(Places.of(id).get("solid", []))
	await Cover.breath()
	await _dress_more(id)
	await Cover.breath()
	_contact.finish()
	add_child(_contact)
	var own := _look.put(m, self)
	Look.lighten_shadow(own)
	Nature.cut_up(own)
	_trees = _look.put(_tall, self)
	_trees.material_override = _look.tall
	Look.lighten_shadow(_trees, true)
	if ASIDE.has(id):
		aside = Shore.new()
		add_child(aside)
		await Cover.breath()
		await aside.build(look, ASIDE[id], 0)
	if INLAND.has(id):
		var further := Shore.new()
		add_child(further)
		if open > 0:
			inland = further
		else:
			behind = further
		await Cover.breath()
		await further.build(look, INLAND[id], open - 1)


## Each place's own plants, stones and small things are put down in world/dress/PLACE.gd: static func dress(shore, nature).
func _dress_more(id: String) -> void:
	var path := "res://world/dress/%s.gd" % id
	if not ResourceLoader.exists(path):
		return
	var nature := Nature.new(self, hash(id) % 1000 + 7)
	nature.apart = true
	var place_kit: GDScript = load(path)
	await Cover.breath()
	await place_kit.dress(self, nature)
	Leads.dress(self, nature)
	await Cover.breath()
	var nodes := nature.finish(_look)
	for node: MeshInstance3D in nodes:
		if node:
			add_child(node)
			if not node.has_meta("no_shadow"):
				Look.lighten_shadow(node, node == nodes[Nature.SINKS])
	_more_trees = nodes[Nature.SINKS]
	_small = nodes[Nature.SMALL]
	if nodes[Nature.STANDS]:
		looks_over(nodes[Nature.STANDS])


## Whether a point is over the tiles, and not on the land around them.
func inside(x: float, z: float) -> bool:
	return tile_height(place, tile_under(x, z)) > -4.0


## Whether a log, rock or trunk stands between something low on the ground and the eye, both in the world's space.
func hides(what: Vector3, eye: Vector3) -> bool:
	var from := to_local(what)
	var way := (to_local(eye) - from).normalized()
	var own := tile_under(from.x, from.z)
	for i in range(1, 40):  # As far as anything reaches up into the line.
		var p := from + way * i * 0.25
		var t := tile_under(p.x, p.z)
		if t != own and kinds.has(t) and p.y < at(t).y + REACH.get(kinds[t], 1.2) or p.y < Headland.high(self, p.x, p.z):
			return true
	return false


static func tile_under(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x + 8.0), floori(z + 8.0))


## Height of whatever ground is at a point in this landing's space: a bank, a slab, or the land around. Below 0 is water.
func floor_at(x: float, z: float) -> float:
	if not decks.is_empty() and decks.has(tile_under(x, z)):
		return decks[tile_under(x, z)]
	if inside(x, z):
		return Ground.height(part_under(place, tile_under(x, z)), x, z)
	var w := Island.landing(place) * Vector3(x, 0, z)
	return Island.ground(w.x, w.z)


## How high the camera must look over at a point: the ground, or what stands on it.
func sight_floor(x: float, z: float) -> float:
	var top := maxf(floor_at(x, z), Headland.high(self, x, z))
	for part in drawn():
		for big: Array in part._big:
			if big[2].has_point(Vector2(x, z)) and big[0].is_visible_in_tree():
				var high := _top_of(big[1], x, z)
				if high > top:  # Posts and ropes are too thin to look over. It has to be as wide both ways.
					high = minf(high, maxf(_top_of(big[1], x - 0.3, z), _top_of(big[1], x + 0.3, z)))
					top = maxf(top, minf(high, maxf(_top_of(big[1], x, z - 0.3), _top_of(big[1], x, z + 0.3))))
	return top


static func _top_of(shape: TriangleMesh, x: float, z: float) -> float:
	var hit := shape.intersect_segment(Vector3(x, 40, z), Vector3(x, 0, z))
	return hit.position.y if hit else 0.0


## Which way a spot looks, if it has a front. `what` is its name in SPOTS, as an idea has it.
func front_of(what: String) -> Vector3:
	return FACES.get(place, {}).get(what.trim_prefix("spot:"), Vector3.ZERO)


## Whether the front of it can be seen from there. True for whatever has none.
func shows_front(at: String, eye: Vector3) -> bool:
	var face := front_of(at)
	if face == Vector3.ZERO:
		return true
	var way := to_local(eye) - self.at(spot(at.trim_prefix("spot:")))
	return Vector2(way.x, way.z).normalized().dot(Vector2(face.x, face.z)) > 0.35


## Something drawn here that is neither the ground nor sinks when it is in front of somebody: the camera looks over it.
func looks_over(node: MeshInstance3D) -> void:
	var box := node.get_aabb()
	_big.append([node, node.mesh.generate_triangle_mesh(), Rect2(box.position.x, box.position.z, box.size.x, box.size.z)])


func is_blocked(at_: Vector3) -> bool:
	return _blocked.has(tile_under(at_.x, at_.z))


## Nobody walks on this tile any more.
func block(tile: Vector2i) -> void:
	_blocked[tile] = true


## Leaves these trees out (tiles on the shared grid) and stands the rest where they were. All that is drawn for a tree knows where
## its foot is, to sink there, so what belongs to it is drawn in one point, where nobody sees it.
func clear_trees(gone: Array) -> void:
	if gone == _cleared:
		return
	for tile: Vector2i in _stood:
		if _stood[tile][0]:
			_blocked[tile] = true
		if _stood[tile][1] != "":
			kinds[tile] = _stood[tile][1]
		sights.append_array(_stood[tile][2])
	_stood.clear()
	for tile: Vector2i in gone:
		var seen := sights.filter(func(s: Array) -> bool: return tile_under(s[1].x, s[1].z) == tile)
		_stood[tile] = [_blocked.has(tile), kinds.get(tile, ""), seen]
		_blocked.erase(tile)
		kinds.erase(tile)
		for s: Array in seen:
			sights.erase(s)
	_cleared = gone.duplicate()
	_clear_all()
	if landing().is_inside_tree():
		landing()._find_cut_off()


## A tree whose foot is there has something to pick, drawn apart from it with Nature.FRUIT_FOOT. `tiles` are those where it is in the way.
func bearing(foot: Vector3, middle: Vector3, tiles: Array) -> void:
	var on := tile_under(foot.x, foot.z) - (Vector2i.ZERO if BESIDE.has(place) else _origin)
	var id := "tree_%d_%d" % [on.x, on.y]
	if not WildFruit.TREES.get(BESIDE.get(place, place), {}).has(id):
		return
	bears[id] = [Vector2(foot.x + Nature.FRUIT_FOOT.x, foot.z + Nature.FRUIT_FOOT.z), middle]
	for tile: Vector2i in tiles + [tile_under(foot.x, foot.z)]:
		bears_on[tile] = id


## These have been picked, and the others have their fruit. It is left out of the one drawing as a cleared tree is, so it costs nothing.
func show_fruit(bare_: Array) -> void:
	var mine := bare_.filter(func(id: String) -> bool: return bears.has(id))
	if mine != _bare:
		_bare = mine
		_clear_all()


func _clear_all() -> void:
	for node: Node in get_children():
		if node is MeshInstance3D:
			_clear_in(node)
			for piece: Node in node.get_children():
				if piece.has_meta("piece") or piece.has_meta("shade"):
					_clear_in(piece)


## What has been cut up beside the game (Nature._hang) still has the trees and the fruit that went in the meantime.
func pieces_came(node: MeshInstance3D) -> void:
	if node == _small and not landing()._spread.is_empty():
		landing()._press_small()
	if node == _small and place in Places.ALL:  # From the beach all of a hill is in view, and its flowers are a dot each.
		for piece: Node in node.get_children():
			(piece as GeometryInstance3D).visibility_range_end = FLOWERS_TO
	if not _cleared.is_empty() or not _bare.is_empty():
		for piece: Node in node.get_children():
			if piece.has_meta("piece"):
				_clear_in(piece)


func _clear_in(node: MeshInstance3D) -> void:
	if node.material_override != _look.tall or node.mesh == null or node.mesh.get_surface_count() == 0:
		return
	if not node.has_meta("whole"):
		node.set_meta("whole", node.mesh)
	node.mesh = _without(node.get_meta("whole"), _cleared, _bare.map(func(id: String) -> Vector2: return bears[id][0]))


## Grass and low leaves lie flat under a cloth that is spread there, and stand up again when it has gone. `cloths` are the
## middles of them, turned as they lie, and `half` is half of how large each is. The landing keeps them for every place
## behind it, because the plants of one reach into the next.
func press_under(cloths: Array, half: Vector2) -> void:
	var all := landing()
	if all._spread.get(place, []) == cloths:
		return
	all._spread[place] = cloths
	if not cloths.is_empty():
		all._spread_half = half
	all._press_small()


func _press_small() -> void:
	var nodes := []
	for part in drawn():
		if is_instance_valid(part._small):
			nodes.append_array([part._small] + part._small.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D))
	var cloths: Array = _spread.values().reduce(func(sum: Array, some: Array) -> Array: return sum + some, [])
	for node: MeshInstance3D in nodes:
		if node.mesh == null or node.mesh.get_surface_count() == 0:
			continue
		if node.has_meta("stood"):
			node.mesh = node.get_meta("stood")
		var whole := node.mesh
		var box := whole.get_aabb()
		var parts := []
		for cloth: Transform3D in cloths:
			if not box.grow(0.05).intersects(cloth * AABB(Vector3(-_spread_half.x, -0.5, -_spread_half.y), Vector3(_spread_half.x * 2.0, 1.5, _spread_half.y * 2.0))):
				continue
			if parts.is_empty():
				parts = Better.parts_of(whole)
			var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
			var back := cloth.affine_inverse()
			for i in points.size():
				var at := back * points[i]
				if absf(at.x) < _spread_half.x and absf(at.z) < _spread_half.y and at.y < 1.0:
					points[i].y = minf(points[i].y, floor_at(points[i].x, points[i].z) - 0.01)
			parts[0][Mesh.ARRAY_VERTEX] = points
		if not parts.is_empty():
			node.set_meta("stood", whole)
			node.mesh = Better.build(parts[0], parts[1] if not parts[1].is_empty() else _copies_in(whole))


static func _without(whole: Mesh, gone: Array, picked := []) -> Mesh:
	if gone.is_empty() and picked.is_empty():
		return whole
	var parts := Better.parts_of(whole)
	var feet: Variant = parts[0][Mesh.ARRAY_CUSTOM1]
	if feet == null:
		return whole
	var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var last := Vector2.INF
	var out := false
	var any := false
	for i in points.size():
		var foot := Vector2(feet[i * 2], feet[i * 2 + 1])
		if foot != last:
			last = foot
			out = tile_under(foot.x, foot.y) in gone or picked.any(func(p: Vector2) -> bool: return p.distance_squared_to(foot) < 0.0001)
		if out:
			points[i] = Vector3(foot.x, 0, foot.y)
			any = true
	if not any:
		return whole
	parts[0][Mesh.ARRAY_VERTEX] = points
	return Better.build(parts[0], parts[1] if not parts[1].is_empty() else _copies_in(whole))


## The simpler copies of a finished mesh that nobody kept, read back from it.
static func _copies_in(whole: Mesh) -> Dictionary:
	var out := {}
	var it := RenderingServer.mesh_get_surface(whole.get_rid(), 0)
	for copy: Dictionary in it.get("lods", []):
		var bytes: PackedByteArray = copy.index_data
		var corners := PackedInt32Array()
		if int(it.vertex_count) > 65536:
			corners = bytes.to_int32_array()
		else:
			corners.resize(bytes.size() / 2)
			for i in corners.size():
				corners[i] = bytes.decode_u16(i * 2)
		out[float(copy.edge_length)] = corners
	return out


## A soft dark patch where something meets the ground.
func shade(where: Transform3D, half: Vector2, dark: float) -> void:
	_contact.add(where, half, dark)


## Whatever looks as if it could be used, taken or sailed away in, and can't, says what it is when it is touched. Silence
## made people try again and again. Never for a hidden spot. `tall` is how much of it stands above its foot, and `reach`
## how near a touch has to be, in points: less for small things beside a path.
func tells(what: String, foot: Vector3, tall := 0.4, reach := 22.0) -> void:
	sights.append([what, foot, foot + Vector3(0, tall, 0), reach])


func _block(m: MeshKit, x: int, y: int, draw: Callable, size: float) -> void:
	_blocked[Vector2i(x, y) + _origin] = true
	kinds[Vector2i(x, y) + _origin] = String(draw.get_method()) if draw.is_standard() else "rock"
	var here := at(Vector2i(x, y) + _origin)
	draw.call(m, here, size)
	_contact.add(Transform3D(Basis.IDENTITY, here), Vector2.ONE * 0.75 * size, 0.6)
	_stands(m, here)


## Everything drawn into `m` since the last call belongs to something standing here.
func _stands(m: MeshKit, here: Vector3) -> void:
	var from := m.anchors.size()
	m.anchors.resize(m.points.size())
	for i in range(from, m.points.size()):
		m.anchors[i] = Vector2(here.x, here.z)


func _scatter(m: MeshKit, count: int, low: int, draw: Callable) -> void:
	if bare:
		return
	for i in count:
		var t := Vector2i(m.rng.randi() % SIZE, m.rng.randi() % 12)
		if level_of(LAYOUTS[place][t.y][t.x]) >= low and not _blocked.has(t + _origin):
			var p := at(t + _origin) + Vector3(m.rng.randf_range(-0.4, 0.4), 0, m.rng.randf_range(-0.4, 0.4))
			p.y = floor_at(p.x, p.z)
			if p.y > 0.05:
				draw.call(p)


func _dress_long_sand(_m: MeshKit) -> void:
	pass  # All of it is in world/dress/long_sand.gd.


func _dress_far_sand(_m: MeshKit) -> void:
	pass  # All of it is in world/dress/far_sand.gd.


func _dress_far_shoulder(_m: MeshKit) -> void:
	pass  # And of this in world/dress/far_shoulder.gd.


func _dress_river_mouth(m: MeshKit) -> void:
	# Trees, reeds and posts are in world/dress/river_mouth.gd.
	_keep_off([[0, 9], [10, 9], [14, 2], [14, 13]])  # Under low leaves.
	# The old river lamp, and everything Bartle has packed.
	_blocked[spot("lamp")] = true
	var lamp := at(spot("lamp"))
	m.tube([lamp, lamp + Vector3(0.05, 1.6, 0), lamp + Vector3(0, 2.7, 0), lamp + Vector3(0.45, 3.0, 0), lamp + Vector3(0.75, 2.75, 0)], [0.10, 0.08, 0.07, 0.05, 0.04], Color("56605f"), 7, 14)
	m.box(lamp + Vector3(0.75, 2.62, 0), Vector3(0.38, 0.06, 0.38), Color("56605f"))
	m.box(lamp + Vector3(0.75, 2.10, 0), Vector3(0.34, 0.06, 0.34), Color("56605f"))
	var bags := [[Vector3(0, 0.22, 0), Vector3(0.7, 0.44, 0.45), Color("8a5a44")], [Vector3(0.02, 0.58, 0), Vector3(0.6, 0.28, 0.4), Color("4f7f86")],
		[Vector3(0, 0.80, 0.02), Vector3(0.42, 0.16, 0.34), Color("e9b44c")], [Vector3(-0.55, 0.16, 0.15), Vector3(0.32, 0.32, 0.3), Color("c9b48a")]]
	_blocked[BAGS] = true  # Not on the one tile that leads to the boards.
	tells("bags", at(BAGS), 1.2)
	for b: Array in bags:
		m.box(at(BAGS) + b[0], b[1], b[2], Vector3(0, m.rng.randf_range(-0.2, 0.2), 0))
	m.tube([at(BAGS) + Vector3(0.1, 0.86, 0), at(BAGS) + Vector3(0.12, 1.25, 0)], [0.02, 0.02], Color("a98a66"), 5, 1)
	m.ball(at(BAGS) + Vector3(0.12, 1.27, 0), Vector3(0.3, 0.09, 0.3), Color("d9694a"), 10, 5)
	for p: Array in [[5, 4], [5, 3], [4, 2], [5, 1], [5, 0]]:  # Flat stones, leading up beside the river.
		_flag(m, at(Vector2i(p[0], p[1])))
	_hook_tree(m)


func _flag(m: MeshKit, p: Vector3) -> void:
	m.ball(p + Vector3(m.rng.randf_range(-0.12, 0.12), -0.032, m.rng.randf_range(-0.12, 0.12)), Vector3(0.36, 0.05, 0.30), m.vary(Color("b4b3a2"), 0.03), 10, 4, 0.05)


## Dead, bare and very tall, in the water beside where the crab rests. One long limb reaches out towards its back.
func _hook_tree(m: MeshKit) -> void:
	var c := Color("a89a88")
	var foot := Vector3(6.2, -1.6, 12.6)
	m.tube([foot, foot + Vector3(0.3, 5.0, 0.2), foot + Vector3(-0.1, 10.0, 0.6), foot + Vector3(0.4, 14.6, 0.2), foot + Vector3(0.1, 17.6, 0.7)], [0.62, 0.42, 0.34, 0.22, 0.07], c, 9, 20)
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		m.tube([foot + Vector3(0, 2.4, 0), foot + Vector3(cos(a) * 1.0, 1.0, sin(a) * 1.0), foot + Vector3(cos(a) * 1.7, -0.6, sin(a) * 1.7)], [0.26, 0.2, 0.12], c.darkened(0.12), 6, 5)
	var end := HOOK + Vector3(0, 0.42, 0)
	m.tube([foot + Vector3(0, 11.0, 0.5), foot + Vector3(-0.5, 13.2, 3.2), end + Vector3(0.1, 0.5, -1.8), end], [0.24, 0.17, 0.11, 0.06], c, 7, 14)
	for t: Array in [[8.4, Vector3(2.6, 1.9, -1.2)], [12.6, Vector3(2.0, 1.8, 0.8)], [14.4, Vector3(-1.4, 1.5, -1.1)], [10.0, Vector3(-1.8, 1.0, -1.6)]]:
		var from: Vector3 = foot + Vector3(0.1, t[0], 0.4)
		m.tube([from, from + t[1] * Vector3(0.6, 0.35, 0.6), from + t[1]], [0.14, 0.09, 0.03], c, 6, 6)
	var iron := Color("4b3f3a")
	m.tube([end + Vector3(0, 0.02, 0), end + Vector3(0, -0.20, 0), end + Vector3(0, -0.34, 0.10), end + Vector3(0, -0.28, 0.22), end + Vector3(0, -0.16, 0.22)], [0.035, 0.035, 0.035, 0.035, 0.02], iron, 6, 14)
	m.ball(end, Vector3(0.10, 0.06, 0.10), iron, 8, 5)
	for i in 2:
		var x := 0.30 * (i * 2 - 1)
		var a := PLANKS + Vector3(x, -0.05, 0.03 * (i * 2 - 1))
		m.stuff = "wood"
		HomeKit.plank(m, a - Vector3(0, 0, 0.85), a + Vector3(0, 0, 0.85), 0.50, 0.07, Color("a3835c") if i else Color("b3946a"))
		m.stuff = "rope"
		for z: float in [-0.7, 0.7]:
			m.stick(PLANKS + Vector3(x * 1.5, -0.12, z), PLANKS + Vector3(-0.02, 2.95, z * 0.75), 0.028, Color("d3b584"), 5)
	m.stuff = ""


# --- The Green Pool --------------------------------------------------------------------------------------------


## What only stands there is in world/dress/green_pool.gd. Here is what keeps people off, the water, and the plants
## that also grow at home.
func _dress_green_pool(_m: MeshKit) -> void:
	raised = {}
	pool_down = 0.0
	floats = Node3D.new()
	add_child(floats)
	_water()
	_keep_off([[0, 13], [0, 10], [15, 13], [15, 10], [0, 4], [15, 5], [3, 14], [1, 6], [14, 7], [13, 9]])  # Trees, and the old fig.
	_keep_off([[2, 9], [12, 9], [13, 12]])  # The stone bowl, the end of the gutter, and Olive's rail.
	_keep_off([[2, 14], [13, 14], [1, 14], [1, 13], [14, 14], [1, 10], [14, 13], [0, 5], [0, 7], [0, 6], [13, 7], [15, 7], [14, 6], [2, 6], [1, 5], [14, 9], [15, 6], [15, 4]])
	for x in SIZE:
		_keep_off([[x, 0], [x, 1], [x, 2], [x, 3]])  # Among the rocks.
	for t: Array in [["broadleaf", 0, 13], ["broadleaf", 0, 10], ["broadleaf", 15, 13], ["broadleaf", 15, 10], ["broadleaf", 0, 4], ["broadleaf", 15, 5],
			["tree_fern", 3, 14], ["tree_fern", 1, 6], ["tree_fern", 14, 7], ["fig", 13, 9], ["ledges", 1, 3], ["ledges", 2, 3], ["ledges", 13, 3], ["ledges", 14, 3]]:
		kinds[Vector2i(t[1], t[2]) + _origin] = t[0]
	var m := MeshKit.new(6)  # In a mesh without a shadow, because they have many leaves and River Mouth is drawn as well.
	for p: Array in [["banana", 1.3, 14.4, 1.5], ["banana", 14.2, 9.9, 1.35], ["ginger", 0.2, 12.5, 1.25], ["ginger", 14.0, 11.6, 1.3], ["nest_fern", 2.6, 5.4, 1.3], ["nest_fern", 9.6, 15.2, 0.9]]:
		if bare and p[0] != "banana":
			continue
		var t := Vector2i(int(p[1]), int(p[2])) + _origin
		_blocked[t] = true
		kinds[t] = p[0]
		m.xf = Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * p[3]), at(t))
		PlantModels.grown(m, p[0])
		m.xf = Transform3D()
		_contact.add(Transform3D(Basis.IDENTITY, at(t)), Vector2.ONE * 0.62 * p[3], 0.65)
	var plants := _look.put(m, self)
	plants.mesh = Nature.simpler(plants.mesh, 0.005)
	plants.set_meta("no_shadow", true)
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air()


# --- The dunes ---------------------------------------------------------------------------------------------------------


## What only stands there is in world/dress/dunes.gd, and what grows there step by step in world/dunes.gd.
func _dress_dunes(_m: MeshKit) -> void:
	for t: Array in Dunes.SOLID:
		_keep_off([[t[0], t[1]]])
		kinds[Vector2i(t[0], t[1]) + _origin] = t[2]
	for id: String in Dunes.PLOTS:  # Hollows in the sand. People go between what grows there, as in the field round them (growing).
		kinds[spot(id)] = "plot"


# --- The Middle, and the burrows ---------------------------------------------------------------------------------------


## What stands there is in world/dress/middle.gd, with the tiles it stands on: [column, row, what a touch says it is].
func _dress_middle(_m: MeshKit) -> void:
	_stand_on(Middle.SOLID)


func _dress_burrows(_m: MeshKit) -> void:
	_stand_on(Burrows.SOLID)


func _stand_on(tiles: Array) -> void:
	for t: Array in tiles:
		_keep_off([[t[0], t[1]]])
		if t[2] != "":
			kinds[Vector2i(t[0], t[1]) + _origin] = t[2]


## Shows how far a place has come back to life (core/revive.gd). `quietly` lets it grow in over some seconds, for
## somebody who is standing there.
func show_revive(sim: Sim, now: float, quietly := false) -> void:
	if place == Dunes.PLACE:
		Dunes.show(self, sim, now, quietly)


## How many pieces of what comes back to life here have yet to be made. That is done once, and is too much for one frame.
func still_to_grow() -> int:
	return Dunes.SHEETS - int(extras.get("sheets_made", 0)) if place == Dunes.PLACE else 0


func grow_next() -> void:
	Dunes.grow_next(self)


## How high the pool stands now.
static func pool_at() -> float:
	return POOL_AT - pool_down


## Lets the pool down, or back up. 1 is as low as it goes. Whatever floats goes with it.
func set_pool(low: float) -> void:
	pool_down = POOL_FALLS * low
	_pool.set_shader_parameter("sink", pool_down)
	floats.position.y = -pool_down
	if animals.has("pool_frogs"):
		animals.pool_frogs.position.y = pool_at()
	_rain.position.y = -pool_down


## The middle of a tile, on the water.
func _over(what: String) -> Vector3:
	var t := spot(what)
	return Vector3(t.x - 7.5, POOL_AT, t.y - 7.5)


## The pool, the fall behind it and the little weir in front are one sheet with its own paint. Red is how near the
## bank a point is, green how fast it falls, blue how close to the foot of the fall.
func _water() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var foot := Vector2(FALL.x, FALL.z + 1.5)
	var wet := func(p: Vector2) -> bool:
		return tile_height(place, Vector2i(floori(p.x + 8.0), floori(p.y + 8.0))) < 0.55
	var grid := {}
	for j in range(2, SIZE * 2 + 1):
		for i in range(2, SIZE * 2 - 1):
			var p := Vector2(i * 0.5 - 8.0, j * 0.5 - 8.0 + _origin.y)
			var near := 0.0
			for a in 8:
				for reach: float in [0.3, 0.8, 1.4]:
					if not wet.call(p + Vector2.from_angle(a * TAU / 8.0) * reach):
						near = maxf(near, 1.0 - reach / 1.9)
			grid[Vector2i(i, j)] = points.size()
			points.append(Vector3(p.x, POOL_AT, p.y))
			colors.append(Color(near, 0.0, smoothstep(3.4, 0.4, p.distance_to(foot))))
	for at_: Vector2i in grid:
		if grid.has(at_ + Vector2i.ONE) and wet.call(Vector2(at_.x * 0.5 - 7.75, at_.y * 0.5 - 7.75 + _origin.y)):
			var a: int = grid[at_]
			var b: int = grid[at_ + Vector2i(1, 0)]
			var c: int = grid[at_ + Vector2i(0, 1)]
			var d: int = grid[at_ + Vector2i.ONE]
			indices.append_array([a, b, c, b, d, c])
	for sheet: Array in [[FALL, 1.05, foot.y + 0.25, POOL_AT, 12], [Vector3(0.5, POOL_AT, -8.0), 1.5, -7.72, -0.05, 3]]:
		var from := points.size()
		for j in sheet[4] + 1:
			var v: float = float(j) / sheet[4]
			for i in 7:
				var u := i / 6.0 * 2.0 - 1.0
				var over := pow(v, 0.55)
				points.append(Vector3(sheet[0].x + u * sheet[1] * (1.0 + 0.25 * v), lerpf(sheet[0].y, sheet[3], v * v * 0.8 + v * 0.2), lerpf(sheet[0].z, sheet[2], over) - 0.10 * u * u))
				colors.append(Color(absf(u), 1.0, v))
		for j in sheet[4]:
			for i in 6:
				var a: int = from + j * 7 + i
				indices.append_array([a, a + 1, a + 7, a + 1, a + 8, a + 7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_pool = ShaderMaterial.new()
	_pool.shader = load("res://look/shaders/pool.gdshader")
	_pool.set_shader_parameter("waves", _look.waves)
	var node := MeshInstance3D.new()
	node.name = "ground_water"
	node.mesh = mesh
	node.material_override = _pool
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Drops that go up, and fireflies after dark: one draw each, and nothing at all when there are none.
func _air() -> void:
	_rain = _swarm(150, 0.0, 6.2)
	_flies = _swarm(26, 1.0, 1.6)
	_rain.visible = false


func _swarm(count: int, glow: float, high: float) -> MultiMeshInstance3D:
	var drop := SphereMesh.new()
	drop.radius = 0.034
	drop.height = 0.068
	drop.radial_segments = 6
	drop.rings = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = drop
	many.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + count
	for i in count:
		var p := Vector3(0, POOL_AT, 0)
		for go in 30:
			p.x = rng.randf_range(-5.6, 5.0) if glow < 0.5 else rng.randf_range(-7.0, 7.0)
			p.z = rng.randf_range(-21.0, -12.6) if glow < 0.5 else rng.randf_range(-20.0, -9.0)
			if glow > 0.5 or tile_height(place, Vector2i(floori(p.x + 8.0), floori(p.z + 8.0))) < 0.0:
				break
		many.set_instance_transform(i, Transform3D(Basis(), p))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/air.gdshader")
	paint.set_shader_parameter("glow", glow)
	paint.set_shader_parameter("high", high)
	var node := MultiMeshInstance3D.new()
	node.name = "ground_air"
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-8, 0, -24), Vector3(16, 8, 16))
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Rain, going up. It starts slowly, lasts most of a minute and thins out again.
func start_rain(seconds := 46.0) -> void:
	_rain_left = seconds
	_rain.set_meta("whole", seconds)


func is_raining() -> bool:
	return _rain_left > 0.0


## Its trees are left out while the player is down on the beach and looking out to sea, when none are in the picture.
## Their shade stays.
func show_trees(on: bool) -> void:
	if leaves:
		leaves.visible = on or leaves.layers == 2
	for node: MeshInstance3D in [_trees, _more_trees]:
		if node:
			node.visible = on or node.layers == 2  # Not left out while they are far.


## Under the hill nothing of the landing outside can be seen, so it isn't drawn. Whoever comes along is.
func show_outside(on: bool) -> void:
	for node: Node in get_children():
		if node is Node3D and not node is Shore and not node is PersonModel and not node is NipperModel and (not on or node.has_meta("outside")):
			if not on and node.visible:
				node.set_meta("outside", true)
				node.visible = false
			elif on:
				node.remove_meta("outside")
				node.visible = true


## What is too small to be made out from the beach is left out until the player comes up the river.
func show_details(on: bool) -> void:
	for node in details:
		node.visible = on
	for id: String in ["olive"]:
		if people.has(id):
			for node: Node3D in people[id].find_children("*", "MeshInstance3D", true, false):
				if node.has_meta("shade"):
					node.visible = on


## Lights of the place's own: fireflies over the bank, or lanterns and lit windows in the cove.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if place in [Dunes.PLACE, "middle", "burrows"] or place in Places.ALL:
		for l: Vector4 in extras.get("lights", []):
			var there := global_transform * Vector3(l.x, l.y, l.z)
			out.append(Vector4(there.x, there.y, there.z, l.w))
		return out
	if extras.has("night"):
		return extras.night.lamps()
	var from := [Vector4(-3.6, 1.3, -11.5, 0.42), Vector4(4.2, 1.4, -12.0, 0.42), Vector4(-4.8, 1.8, -16.5, 0.42)]
	if place == "washing_cove":  # Two huts, the washing, both sides of the jetty and its end.
		from = [Vector4(-4.9, 2.2, -0.9, 0.6), Vector4(4.7, 1.8, 0.1, 0.6), Vector4(0.5, 2.7, 0.7, 0.8), Vector4(2.35, 2.3, 5.2, 0.7), Vector4(-2.65, 2.3, 5.3, 0.7), Vector4(0.95, 1.5, 7.5, 0.6)]
	for p: Vector4 in from:
		var w := global_transform * Vector3(p.x, p.y, p.z)
		out.append(Vector4(w.x, w.y, w.z, p.w))
	if place == "green_pool":
		out.append_array(GivenBack.lamps(landing()))
	return out


func _dress_grass_shoulder(m: MeshKit) -> void:
	Headland.grass_shoulder(self, m)


func _dress_sounding_caves(m: MeshKit) -> void:
	Headland.sounding_caves(self, m)


## What only stands there is in world/dress/washing_cove.gd. Here is what keeps people off, and what the stories need.
func _dress_washing_cove(m: MeshKit) -> void:
	for h: Array in [[2, 5], [13, 6], [14, 2], [1, 1]]:  # Four huts.
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				_blocked[Vector2i(h[0] + dx, h[1] + dy)] = true
				kinds[Vector2i(h[0] + dx, h[1] + dy)] = "hut"
	_keep_off([[4, 8], [5, 8], [6, 8], [7, 8], [8, 8], [0, 4], [3, 3], [12, 4], [13, 0], [5, 7], [11, 6]])  # The posts, the washing, and under three roofs. Nell's basket and the foot of her stairs.
	Scenery.boat(m, at(Vector2i(13, 12)) + Vector3(0.2, 0.12, 0), 0.7, Color("3d7f8c"))
	_keep_off([[13, 12], [12, 12], [14, 12], [13, 11], [12, 11], [14, 11]])
	Scenery.boat(m, Vector3(4.2, 0.2, 6.9), -0.5, Color("e8c069"))
	for along: float in [-0.8, 0.0, 0.8]:
		tells("moored_boat", Vector3(4.2, 0.2, 6.9) + Vector3(0, 0, along).rotated(Vector3.UP, -0.5), 0.4)
	for y in [13, 15]:
		m.stick(Vector3(0.95, 0.4, y - 7.5), Vector3(0.95, 1.1, y - 7.5), 0.07, Color("7a5f48"))
	m.glow = 1.0
	m.ball(Vector3(0.95, 1.22, 7.5), 0.12, Color("ffe2a0"), 8, 6)
	m.glow = 0.0


# --- Things that change ---------------------------------------------------------------------------------------


## A four-pointed star that always faces the player.
static func _star() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "star"
	if _star_mesh == null:
		var points := PackedVector3Array()
		for k in 8:
			var a := k * TAU / 8.0
			var b := (k + 1) * TAU / 8.0
			points.append_array([Vector3.ZERO, Vector3(sin(b), cos(b), 0) * (0.52 if k % 2 else 0.08), Vector3(sin(a), cos(a), 0) * (0.08 if k % 2 else 0.52)])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		_star_mesh = ArrayMesh.new()
		_star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = Color("fff6d2")
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		light.billboard_keep_scale = true
		light.no_depth_test = true
		light.disable_fog = true
		light.render_priority = 5
		_star_mesh.surface_set_material(0, light)
	m.mesh = _star_mesh
	m.position = Vector3(0, 0.42, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


## If the lamp was left dark, Bartle comes to sit on the shell some days instead.
static func bartle_is_visiting(sim: Sim) -> bool:
	return sim.state.choices.get("c_lamp", "") == "dark" and int(sim.state.visit.number) % 3 == 2 and not FerryHouse.meets(sim) and Folk.usual_place(sim, "bartle") == "river_mouth" and not sim.has_just_chosen("c_lamp")


func lamp_position() -> Vector3:
	return at(spot("lamp")) + Vector3(0.75, 2.36, 0)


func animate(time: float, dt: float, watcher: Vector3) -> void:
	Headland.animate(self, time, dt, watcher)
	Cove.animate(self, time, dt, watcher)
	for id: String in animals:
		var node: Node3D = animals[id]
		match id:
			"crablets":
				(node as Crablets).step(time, dt, watcher)
			"tree_frog":
				var near := watcher.distance_to(node.position) < 2.6
				Regulars.live(node, dt, watcher)
				if near:
					var d := watcher - node.position
					node.rotation.y = lerp_angle(node.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 3.0))
			"hawk_moths":
				for i in node.get_child_count():
					fly_moth(node.get_child(i), time, i, 0.8, Vector3(0, 1.2, 0))
					Regulars.flutter(node.get_child(i), dt, true)
			"water_dragon":
				Regulars.live(node, dt, watcher, _look.night < 0.5)
			"flying_fox":
				Regulars.live(node, dt, watcher, _look.night > 0.3)
			"pool_frogs":
				for i in node.get_child_count():
					Regulars.live(node.get_child(i), dt, watcher - node.position)
	if _fern and _pool.get_shader_parameter("steps").z == 0.0:
		var stir := maxf(0.0, sin(time * 0.9)) * sin(time * 13.0)
		_fern.rotation = Vector3(0.10 * stir, 0, 0.13 * stir)
	if _rain:
		_rain_left = maxf(0.0, _rain_left - dt)
		var whole: float = _rain.get_meta("whole", 46.0)
		var much := smoothstep(0.0, 6.0, whole - _rain_left) * smoothstep(0.0, 8.0, _rain_left)
		_rain.visible = _rain_left > 0.0
		_flies.visible = _look.night > 0.05
		_pool.set_shader_parameter("rain", much)
		_rain.material_override.set_shader_parameter("amount", much)
		_flies.material_override.set_shader_parameter("amount", _look.night)
	if inland:
		inland.animate(time, dt, watcher)
	for who: String in people:
		if led.has(who):
			continue
		FolkHabits.live(people[who], who, time, dt, to_global(watcher))
		people[who].step(dt, false)


static func fly_moth(moth: Node3D, time: float, i: int, radius: float, about: Vector3) -> void:
	var a := time * (1.3 + 0.2 * i) + i * 2.1
	moth.position = about + Vector3(cos(a) * radius, 0.22 * sin(time * 2.3 + i), sin(a) * radius * 0.8)
	moth.rotation.y = -a


# --- In world/shore_life.gd -----------------------------------------------------------------------------------


func show_pickups(spots: Array, growing := {}, lies := 0, find := {}) -> void:
	life.show_pickups(spots, growing, lies, find)


func set_patch(id: String, ready: bool) -> void:
	life.set_patch(id, ready)


func patch_middle(id: String) -> Vector3:
	return life.patch_middle(id)


func glimmer(time: float, idle: float, wanted := [], still := false) -> void:
	life.glimmer(time, idle, wanted, still)


func pickup_tile(i: int) -> Vector2i:
	return life.pickup_tile(i)


func show_life(sim: Sim) -> void:
	life.show_life(sim)


func _show_steps(found: bool) -> void:
	life._show_steps(found)


func animal_middle(id: String) -> Vector3:
	return life.animal_middle(id)


func _add_animal(id: String, node: Node3D) -> void:
	life._add_animal(id, node)
