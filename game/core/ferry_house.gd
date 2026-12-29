class_name FerryHouse
extends RefCounted
## The old boathouse at River Mouth once somebody waits in it. After his meal Bartle asks to be shown inside. A bench is made
## for it there, and from then on the lantern stays lit and its window can be seen from the beach.
## Kept with the rest of that room (Calm.part, "boathouse"): `bench`, the thing itself as it lay in the satchel, and
## `bench_at`, which of PLACES it stands in.

const ASKS := "f_bench"
const SHOWN := "boathouse_shown"  ## He has been inside.
const DONE := "boathouse_bench"
const DOOR := Vector2i(13, 12)  ## Where he waits: beside the door, on the grass, so that the boards stay free.
const BENCH := "bench"
## Where the bench can stand: its middle, how it is turned, and the tiles under it. All of them in view on a narrow phone.
const PLACES := [
	[Vector3(0.62, 0, -1.25), 0.0, [Vector2i(0, -1), Vector2i(1, -1)]],
	[Vector3(-0.75, 0, 0.10), 0.75, [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(-1, 1)]],
	[Vector3(1.20, 0, 0.30), -0.75, [Vector2i(1, 0), Vector2i(2, 1)]],
]


static func is_open(sim: Sim) -> bool:
	return Favours.is_open(sim, ASKS) and not sim.seen(DONE)


## Whether he is to be found at the door. He walks over from Washing Cove for it, but not from a seat on the crab: then he
## comes in behind the player.
static func meets(sim: Sim) -> bool:
	return is_open(sim) and not Folk.is_aboard(sim, "bartle")


static func bench(sim: Sim) -> Dictionary:
	var item: Variant = Calm.part(sim, "boathouse").get("bench")
	if item is Dictionary and item.get("id") is String and item.id == BENCH:
		return item
	return {"id": BENCH} if DONE in sim.state.get("steps_seen", []) else {}  # A damaged record: he still has somewhere to sit.


static func is_lit(sim: Sim) -> bool:
	return not bench(sim).is_empty()


static func place(sim: Sim) -> int:
	var at: Variant = Calm.part(sim, "boathouse").get("bench_at", 0)
	return clampi(int(at), 0, PLACES.size() - 1) if at is float or at is int else 0


## One that lies in the satchel, or one made now of what is there. Returns whether there is one.
static func put(sim: Sim, at: int, now: float) -> bool:
	if is_lit(sim) or sim.stored_count(BENCH) < 1 and not sim.make(BENCH):
		return false
	var item := sim._take_stored(BENCH)
	item.erase("fresh")
	sim.was_made(BENCH, now)
	Calm.part(sim, "boathouse").merge({"bench": item, "bench_at": at}, true)
	sim.mark_seen(SHOWN)
	sim.mark_seen(DONE)
	sim.dirty = true
	return true


## The next place it can go. While the old bucket stands by the back wall there is no room for it there.
static func after(at: int, bucket: bool) -> int:
	at = (at + 1) % PLACES.size()
	return 1 if at == 0 and bucket else at
