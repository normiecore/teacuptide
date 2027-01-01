class_name FolkHabits
extends RefCounted
## What the people met ashore do while they wait. Each has a round of small habits of their own. When somebody comes near they
## notice, look up, and greet them once in their own way. After a while they go back to what they were doing, with a look
## over now and then. Nothing here is asked for or missed: it is only who they are.

const NEAR := 3.2
const GONE := 4.4  ## Further off than this they stop minding you.
const STAY := 7.0  ## Seconds before they go back to what they were doing.
const AGAIN := 25.0  ## Nobody is greeted twice within this many seconds.
## Habits from FolkPerson._busy(), one after another, and for how many seconds each. "" is standing at ease.
const ROUNDS := {
	"baker": [["", 6.0], ["dust", 2.7], ["", 9.0], ["dust", 3.7]],
	"mapmaker": [["", 4.0], ["ear", 0.7], ["measure", 4.0], ["note", 5.0], ["measure", 2.6], ["note", 4.0], ["ear", 0.7]],
	"choir_low": [["hum", 17.6], ["", 5.0]],
	"choir_high": [["trill", 13.2], ["", 4.0]],
	"postie": [["", 4.0], ["count", 4.6], ["lost", 1.7], ["count", 3.4], ["lost", 2.0]],
	"gardener": [["", 6.0], ["turn", 4.0], ["", 9.0]],
	"boat_child": [["", 2.4], ["blow", 7.2], ["", 1.5], ["lift", 3.4]],
	"holiday": [["sun", 3.4], ["", 2.4], ["sun", 2.6], ["", 9.0]],
	"p": [["", 5.0], ["lantern", 7.0], ["", 6.0]],
	"bartle": [["", 6.0], ["watch", 5.5], ["", 4.0]],
	"nell": [["fold", 12.0], ["", 5.0]],
	"olive": [["", 5.0], ["fold", 12.0], ["watch", 4.0]],
	"ines": [["sketch", 9.0], ["", 1.8]],
	"keyholder": [["count", 4.6], ["", 7.0], ["count", 3.0], ["lost", 1.4], ["", 6.0]],
	"roofer": [["watch", 6.0], ["", 4.0], ["measure", 3.4], ["watch", 4.0], ["", 7.0]],
	"pianist": [["hum", 8.8], ["", 4.0], ["note", 4.0], ["", 6.0]],
	"tam": [["", 6.0], ["sip", 2.6], ["watch", 5.0], ["", 3.0], ["sip", 2.2]],
}
## How each says hello: a gesture, a habit held out for a moment, or both.
const HELLO := {
	"baker": ["", "offer"], "mapmaker": ["wave", ""], "choir_low": ["bow", ""], "choir_high": ["clap", ""], "postie": ["wave", ""],
	"gardener": ["", "show"], "boat_child": ["", "lift"], "holiday": ["wave", "peek"], "p": ["", "lantern"],
	"bartle": ["wave", ""], "nell": ["wave", ""], "ines": ["wave", ""], "olive": ["wave", ""], "tam": ["wave", ""],
	"keyholder": ["", "count"], "roofer": ["", "watch"], "pianist": ["wave", ""],
}
const OUT_THERE := ["measure", "sun", "watch", "lantern"]  ## They look up and away for these.

static var still := false  ## For a player who asked for less movement: they sway less, and stay on their spot.


## One frame of somebody's life. `near` is the feet of whoever has come by, in the world, or null. The caller steps them.
static func live(p: PersonModel, id: String, time: float, dt: float, near: Variant) -> void:
	var folk := p as FolkPerson
	if folk == null or not folk.is_inside_tree() or not ROUNDS.has(id):
		return
	var m := folk.minds
	if m.is_empty():
		m.merge({"way": p.rotation.y, "at": 0, "left": 1.0 + fposmod(time * 3.7 + id.length() * 1.3, 3.0), "with": 0.0, "hush": 0.0, "look": 3.0})
		folk._faced = p.rotation.y
	m.hush = maxf(0.0, m.hush - dt)
	folk.calm = still
	var way := Vector3.ZERO if near == null else (near as Vector3) - p.global_position
	var far := Vector2(way.x, way.z).length() if near != null else INF
	if far < (GONE if m.with > 0.0 else NEAR):
		if m.with == 0.0:
			_notice(folk, id)
		m.with += dt
	elif m.with > 0.0:
		m.with = 0.0
		m.look = 2.0
	if folk.gaze != Vector3.INF:  # Talking up close: to whoever holds the phone, with half an eye on where they stand.
		var to := folk.gaze - p.global_position
		var yaw := atan2(to.x, to.z)
		if near != null and far > 0.4:
			yaw += clampf(wrapf(atan2(way.x, way.z) - yaw, -PI, PI), -CloseUp.ASIDE, CloseUp.ASIDE)
		if folk.action == "" and folk.gesture != "twirl":
			folk.rotation.y = lerp_angle(folk.rotation.y, yaw - folk.get_parent_node_3d().global_rotation.y, 1.0 - exp(-dt * 6.0))
		folk.habit = ""
		return
	if m.has("shows"):  # Somebody is being shown to the player (play/introduces.gd).
		folk.habit = m.shows
		return
	var with: float = m.with
	var turned: float = m.way
	if with > 0.0:
		turned = atan2(way.x, way.z)
		if folk.get_parent_node_3d():
			turned -= folk.get_parent_node_3d().global_rotation.y
	if folk.action == "" and folk.gesture != "twirl":
		folk.rotation.y = lerp_angle(folk.rotation.y, turned, 1.0 - exp(-dt * 3.4))
	var face := Vector3(0, 1.15, 0)
	if with > 0.0 and with < STAY or folk.talking > 0.0 and near != null:
		folk.look_at_point((near as Vector3) + face, 0.3)
		if folk.talking > 0.0:
			folk.habit = ""
		elif with > 0.45:  # A moment to see who it is.
			folk.habit = HELLO[id][1] if m.get("hello", false) and with < 3.4 and folk.action == "" else ""
			if m.get("hello", false) and folk.gesture == "" and not m.waved:
				m.waved = true
				folk.be_glad(1.6)
				if HELLO[id][0] != "" or folk.action != "":
					folk.play(HELLO[id][0] if HELLO[id][0] != "" else "wave")
		return
	_go_on(folk, id, dt)
	if with > 0.0:  # A look over, now and then.
		m.look -= dt
		if m.look < 0.0 and folk.habit not in OUT_THERE:
			folk.look_at_point((near as Vector3) + face, 1.4)
			m.look = 5.0 + 1.7 * (id.length() % 4)


static func _notice(folk: FolkPerson, id: String) -> void:
	var m := folk.minds
	m.hello = m.hush <= 0.0
	m.waved = false
	if m.hello:
		m.hush = AGAIN
		if id in ["postie", "boat_child", "mapmaker"]:  # They were far away.
			folk.be_amazed(0.6)


## The next thing in their round, when it is time for it.
static func _go_on(folk: FolkPerson, id: String, dt: float) -> void:
	var m := folk.minds
	var round_: Array = ROUNDS[id]
	m.left -= dt
	if m.left <= 0.0:
		m.at = (int(m.at) + 1) % round_.size()
		m.left = round_[m.at][1]
		if id == "holiday" and not still and round_[m.at][0] == "":
			folk.shuffle()
	var now: String = round_[m.at][0] if folk.action == "" else ""
	if folk.habit != now:
		folk.habit = now
		if now in OUT_THERE:
			var up: float = {"sun": 5.0, "measure": 0.6, "lantern": 0.0, "watch": 0.2}[now]
			folk.look_at_point(folk.global_transform * Vector3(0.8 if now == "sun" else 0.0, 1.2 + up, 7.0), m.left)
