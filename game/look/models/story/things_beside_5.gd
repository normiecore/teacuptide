extends RefCounted
## What stands about in the town on the hill for its side story (data/story/jobs_beside_5.json): the table in the square, and slates.

const SLATE := Color("55626d")
const PAPER := Color("fbf3df")
const TEN := 10


static func draw(m: MeshKit, what: String, _at: Transform3D, _ground: Callable) -> bool:
	match what:
		"hill_table":
			HillTable.table(m)
			HillTable.stools(m, ["keyholder"])
			HillTable.laid_for_one(m)
		"hill_table_all":
			HillTable.table(m)
			HillTable.stools(m, ["keyholder", "roofer", "pianist"])
			HillTable.laid_for_all(m)
		_:
			return false
	return true


## The player's own place: at the end of the table, or on the board they brought.
static func own_place(m: MeshKit, at: Transform3D, on_board: bool) -> void:
	m.xf = at
	var x := -0.80
	if on_board:
		HillTable.board(m)
		x = HillTable.BOARD - 0.16
	HillTable.plate(m, Vector3(x, HillTable.TOP, 0.02), HillTable.CREAM)
	HillTable.toast(m, Vector3(x, HillTable.TOP, 0.02), 0.9)
	HillTable.cup(m, Vector3(x + 0.05, HillTable.TOP, 0.21), HillTable.BLUE, 2.0)
	var seat := seat_at(on_board)
	m.xf = at * Transform3D(Basis.IDENTITY, seat - HillTable.SEATS.roofer[0])
	HillTable.stools(m, ["roofer"])
	m.xf = Transform3D.IDENTITY


static func seat_at(on_board: bool) -> Vector3:
	return HillTable.ON_BOARD if on_board else HillTable.SEATS.you[0]


## So many tens of slates, each ten stood on edge and leaning on the one before.
static func slates(m: MeshKit, at: Transform3D, tens: int) -> void:
	m.xf = at
	for k in tens:
		ten(m, Transform3D(Basis(Vector3.UP, 0.05 * (k % 3 - 1)), Vector3(0.02 * (k % 2), 0.0, 0.40 * (tens - 1) * 0.5 - 0.40 * k)))
	m.xf = Transform3D.IDENTITY


static func ten(m: MeshKit, at: Transform3D) -> void:
	var was := m.xf
	m.xf = was * at
	for i in TEN:
		m.box(Vector3(0.012 * sin(i * 2.3), 0.145, 0.032 * (i - 4.5)), Vector3(0.40, 0.29, 0.016), m.vary(SLATE, 0.07), Vector3(-0.13, 0, 0), 0.0)
	m.xf = was


## Somebody's card, sticking out of one of the boxes at the gate.
static func envelope(m: MeshKit, at: Vector3) -> void:
	m.box(at, Vector3(0.17, 0.012, 0.20), PAPER, Vector3(0.45, 0.12, 0.06), 0.0)
	m.box(at + Vector3(0.05, 0.035, 0.068), Vector3(0.035, 0.008, 0.035), Color("c4553c"), Vector3(0.45, 0.12, 0.06), 0.0)
