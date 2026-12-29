class_name OurLink
extends Node
## Our own server in the same words as Apple's (native/apple_link/apple.m), so that an iPhone and an Android phone can meet
## and leave things for each other. friends/apple.gd asks this one when `shellbound/friends_server` in project.godot holds an
## address. With "" there, or on a computer, nothing in this file is ever made.
##
## asks:    start | code {room} | stop_looking | send {to, sure, text} | leave | publish {id, text} | visit {id} | unpublish {id}
##          ring {id, to, n} | bells_here {phone, code, all: [{to, kind, text}]}, what this phone wants to be told of while the game is closed
## happens: as at the top of apple.m | bells_here {ok}
##
## There are two ways to the server. What waits for somebody is a note, asked for one at a time over https. People who play
## at once share a room, which is one line kept open. The names of notes and rooms are worked out from codes, so the server
## never hears a code as a name. The key says who we are, and goes nowhere but to our own server.
##
## Nothing here goes by the length of a frame: the line runs on in the world outside, also where a test hurries the game.

signal happened(event: Dictionary)

const DOES := ["start", "code", "stop_looking", "send", "leave", "publish", "visit", "unpublish", "ring", "bells_here"]
const OPENS := 15.0  ## Seconds a line may take to open.
const PING := 25.0  ## Seconds between two signs that this phone is still there. The server answers without waking the room.
const PONG := 10.0  ## Seconds without an answer, or anything else, before the line counts as broken.
const STEADY := 10.0  ## A line that lasted this long is opened again when it breaks. A shorter one counts as a line that can't be had.
const AGAIN := 1.0
const TAKEN_OVER := 4001  ## The server's word for: your home is in this room on another phone now.
const LEAVE_IT := 60.0  ## Seconds before we try to get the place back, or the two phones would push each other out all day.
const SAY_GOODBYE := 3.0  ## Seconds a line that is being closed gets to deliver its last words.
const NOTE_WAITS := 60.0  ## Longer than friends/letters.gd waits, so that what still arrives is told as having strayed.
const APART := 1.0 / 6.0  ## Seconds between two calls. Cloudflare turns an internet address away for 10 seconds after 100 calls in 10, and a family shares one.
const TOO_MANY := 429  ## The word for: that was a lot at once.
const ASK_LATER := 5.0  ## Seconds before the same is asked again then, or a line that was refused is tried again,
const ASK_UNTIL := 18.0  ## as long as whoever asked is sure to be waiting still.
const MOST_IN_NOTE := 900000  ## Bytes.
const MOST_TO_SAY := 100000  ## Bytes in one message.
const PER_SECOND := 35.0  ## Messages. The server hangs up on more than 40, or 120 at once.
const AT_ONCE := 100.0
const FOR_SURE_ONES := 20.0  ## Of those, kept for what has to arrive.
const MOST_WAITING := 2000  ## Messages that have to arrive and can't go yet. With more the line is no use.
const BUFFER := 1 << 20
const LATE_ANYWAY := 1 << 16  ## Bytes still on their way out, beyond which where somebody stands now would only arrive too late.
const MOST_PEOPLE := 8
const LONGEST_NAME := 24
const NOT_YOURS := 10  ## As CloudKit counts, because friends/letters.gd does.
const NOT_THERE := 11
const NO_ANSWER := 1

static var on_phone := false  ## Said by friends/apple.gd. A computer, and every test on one, stays away from the real server.
static var ahead := 0.0  ## Seconds a test has let pass at once.

var address := ""
var who: Callable  ## func() -> {key, name}, or {} while no home is open, or nobody there has been told of our server. Asked each time, because another home may have been opened.
var threads := true  ## Off in a test that plays both ends.
var per_second := PER_SECOND  ## A test that hurries has more.
var apart := APART  ## And less.
var _news: Array[Dictionary] = []  ## Told in _process, never while somebody is still asking.
var _queue: Array[Dictionary] = []  ## What is still to be asked for: {what, id, how, path, body, key, since}
var _next := 0.0  ## When the next may go.
var _asks := {}  ## HTTPRequest to one of those, with `until`.
var _later: Array[Dictionary] = []  ## Those that were too many, with `again`.
var _room := ""  ## The one we want to be in.
var _key := ""  ## Whose line it is.
var _line: WebSocketPeer
var _closing := []  ## [line, until]
var _looking := false  ## Whoever asked still waits for somebody to come.
var _there := {}  ## ID to name.
var _is_open := false
var _began := 0.0
var _dial_at := -1.0
var _sought := 0.0  ## Since when we have tried to get this line.
var _not_before := -INF
var _pinged := 0.0
var _unanswered := false
var _waiting: Array[String] = []
static var tells_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/server_notifications` in project.godot.
var _may := AT_ONCE
var _counted := 0.0


static func is_address(text: String) -> bool:
	return text.begins_with("https://") or text.begins_with("http://127.0.0.1:")


static func is_on() -> bool:
	var at: String = ProjectSettings.get_setting("shellbound/friends_server", "")
	return is_address(at) and (on_phone or not at.begins_with("https://"))


## Whether it also sends notifications to phones: see friends/bells.gd.
static func tells() -> bool:
	var is_on: bool = ProjectSettings.get_setting("shellbound/server_notifications", false)  # In steps on purpose: see works() in friends/apple.gd.
	if tells_on != null:
		is_on = tells_on
	return is_on


static func note_name(id: String) -> String:
	return ("note " + id).sha256_text().left(40)


static func room_name(code: String) -> String:
	return ("room " + code).sha256_text().left(40)


## Who the others see. Nobody can work out the ID from it.
static func seen(key: String) -> String:
	return ("friend " + PlayerId.id_for(key)).sha256_text().left(24)


func _init(at: String) -> void:
	address = at.trim_suffix("/")


## False when it can't be done here, as with the iPhone's.
func ask(what: String, with := {}) -> bool:
	match what:
		"start": _start()
		"code": _look_in(str(with.get("room", "")))
		"stop_looking":
			_looking = false
			if _there.is_empty():
				_leave()
		"send": _say(str(with.get("to", "")), Friends.yes(with.get("sure")), str(with.get("text", "")))
		"leave": _leave()
		"publish": _put_note(str(with.get("id", "")), str(with.get("text", "")))
		"visit": _ask(what, str(with.get("id", "")), HTTPClient.METHOD_GET, "/v1/notes/")
		"unpublish": _ask(what, str(with.get("id", "")), HTTPClient.METHOD_DELETE, "/v1/notes/")
		"ring": _ask(what, str(with.get("id", "")), HTTPClient.METHOD_PUT, "/v1/bells/", JSON.stringify({"to": str(with.get("to", "")), "n": int(with.get("n", 0))}))
		"bells_here": _ask(what, "", HTTPClient.METHOD_PUT, "/v1/phone", JSON.stringify(with))
		_: return false
	return true


func _start() -> void:
	var me := _me()
	if me.is_empty():
		_tell("sign_in_failed", {"why": "No home is open.", "silent": true})
	else:
		_tell("signed_in", {"id": seen(me.key), "name": me.name, "most": Party.MOST, "allowed": true, "personal": true})


func _me() -> Dictionary:
	var me: Variant = who.call() if who.is_valid() else {}
	return me if me is Dictionary and me.has_all(["key", "name"]) else {}


func _tell(what: String, more := {}) -> void:
	_news.append({"e": what}.merged(more))


func _process(_dt: float) -> void:
	_step_notes()
	_step_line()
	_step_closing()
	while not _news.is_empty():
		happened.emit(_news.pop_front())


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_RESUMED:  # The line may have gone while the phone was away. This finds out.
			if _is_open:
				_ping()
		NOTIFICATION_PREDELETE:
			if _line:
				_line.close()


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0 + ahead


# --- Notes --------------------------------------------------------------------------------------------------------


func _put_note(id: String, text: String) -> void:
	if text.to_utf8_buffer().size() > MOST_IN_NOTE:
		_note_failed("publish", id, NO_ANSWER, "It is too long.")
	else:
		_ask("publish", id, HTTPClient.METHOD_PUT, "/v1/notes/", text)


## The key is that of the home which is open now, also when the question has to wait and another is opened meanwhile.
func _ask(what: String, id: String, how: HTTPClient.Method, path: String, body := "") -> void:
	var me := _me()
	if me.is_empty() or not is_inside_tree():
		_note_failed(what, id, NO_ANSWER, "No home is open.")
		return
	_queue.append({"what": what, "id": id, "how": how, "path": path, "body": body, "key": me.key, "since": _now()})
	_ask_next()


func _ask_next() -> void:
	if not _queue.is_empty() and _now() >= _next:
		_next = _now() + apart
		_go(_queue.pop_front())


func _go(of: Dictionary) -> void:
	var headers := PackedStringArray(["Authorization: Key " + of.key])
	if of.how == HTTPClient.METHOD_PUT:
		headers.append("Content-Type: " + ("application/json" if of.what in ["ring", "bells_here"] else "text/plain; charset=utf-8"))
	if of.what == "publish" and of.id.begins_with("invite-"):
		headers.append("Kind: invite")
	var web := HTTPRequest.new()
	web.use_threads = threads
	web.max_redirects = 0  # The key goes along with every request, and nowhere else.
	web.body_size_limit = MOST_IN_NOTE + 1000
	add_child(web)
	of.until = _now() + NOTE_WAITS
	_asks[web] = of
	web.request_completed.connect(_answered.bind(web))
	if web.request(address + of.path + ("" if of.what == "bells_here" else note_name(of.id)), headers, of.how, of.body) != OK:
		_answered(HTTPRequest.RESULT_REQUEST_FAILED, 0, [], [], web)


func _answered(result: int, code: int, headers: PackedStringArray, body: PackedByteArray, web: HTTPRequest) -> void:
	if not _asks.has(web):
		return
	var of: Dictionary = _asks[web]
	_asks.erase(web)
	web.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS:
		code = 0
	if code == TOO_MANY and _now() - of.since < ASK_UNTIL - ASK_LATER:
		of.again = _now() + ASK_LATER
		_later.append(of)
		return
	match [of.what, code]:
		["visit", 200]: _tell("visited", {"id": of.id, "found": true, "text": body.get_string_from_utf8(), "saved": _saved(headers)})
		["visit", 404]: _tell("visited", {"id": of.id, "found": false, "text": "", "saved": 0.0})
		["publish", 204], ["ring", 204]: _tell("published", {"id": of.id})
		["bells_here", 204]: _tell("bells_here", {"ok": true})
		["unpublish", 204]: _tell("unpublished", {"id": of.id})
		["unpublish", 404]: _note_failed(of.what, of.id, NOT_THERE, "")
		["publish", 403], ["ring", 403], ["unpublish", 403]: _note_failed(of.what, of.id, NOT_YOURS, "")
		_: _note_failed(of.what, of.id, NO_ANSWER, "%d %d" % [result, code])


func _note_failed(what: String, id: String, code: int, why: String) -> void:
	if what == "bells_here":
		_tell(what, {"ok": false, "why": why})
		return
	_tell("cloud_failed", {"about": what, "id": id, "code": code, "domain": "ours", "why": why})


static func _saved(headers: PackedStringArray) -> float:
	for line in headers:
		if line.get_slice(":", 0).strip_edges().to_lower() == "saved":
			return line.get_slice(":", 1).to_float()
	return 0.0


func _step_notes() -> void:
	for web: HTTPRequest in _asks.keys():
		if _asks.has(web) and _now() > _asks[web].until:
			web.cancel_request()
			_answered(HTTPRequest.RESULT_TIMEOUT, 0, [], [], web)
	while not _later.is_empty() and _now() >= _later[0].again:
		_queue.append(_later.pop_front())
	_ask_next()


# --- The room -----------------------------------------------------------------------------------------------------


## Whoever is in it already stays in it, so asking again costs nothing.
func _look_in(code: String) -> void:
	var me := _me()
	_looking = true
	if code == "" or me.is_empty():
		_give_up("There is nowhere to look.", 0)
		return
	if room_name(code) == _room and me.key == _key:
		return
	_leave()
	_looking = true
	_room = room_name(code)
	_key = me.key
	_dial_at = maxf(_now(), _not_before)
	_sought = _dial_at


func _leave() -> void:
	_looking = false
	_room = ""
	_dial_at = -1.0
	_hang_up()


## Whoever leaves isn't told who was there. Whoever asked us to knows.
func _hang_up() -> void:
	_there.clear()
	if _line:
		if _is_open:
			_send_waiting()
		_line.close()
		_closing.append([_line, _now() + SAY_GOODBYE])
	_line = null
	_is_open = false
	_waiting.clear()


## The line can't be had. Whoever is still looking hears of it, and says when to look again.
func _give_up(why: String, code: int) -> void:
	var was_looking := _looking
	_leave()
	if was_looking:
		_tell("looking_failed", {"why": why, "domain": "ours", "code": code})


func _dial() -> void:
	_dial_at = -1.0
	_next = maxf(_next, _now()) + apart  # It counts as a call too.
	_began = _now()
	_line = WebSocketPeer.new()
	_line.handshake_headers = PackedStringArray(["Authorization: Key " + _key])
	_line.inbound_buffer_size = BUFFER
	_line.outbound_buffer_size = BUFFER
	if _line.connect_to_url("ws" + address.trim_prefix("http") + "/v1/live?room=" + _room) != OK:
		_give_up("The line could not be opened.", 0)


func _step_line() -> void:
	if _dial_at >= 0.0 and _now() >= _dial_at:
		_dial()
	if _line == null:
		return
	_line.poll()
	match _line.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if _now() - _began > OPENS:
				_give_up("The server did not answer.", 0)
		WebSocketPeer.STATE_OPEN:
			if not _is_open:
				_opened()
			_hear_all()
			if _line:
				_keep_alive()
			if _line:
				_send_waiting()
		WebSocketPeer.STATE_CLOSED:
			_hear_all()  # What came before the end.
			if _line:
				_broke(_line.get_close_code())


func _opened() -> void:
	_is_open = true
	_began = _now()
	_pinged = _now()
	_unanswered = false
	_may = AT_ONCE
	_counted = _now()
	_line.send_text(JSON.stringify({"hello": {"v": 1, "name": str(_me().get("name", "")).left(LONGEST_NAME)}}))


func _broke(code: int) -> void:
	var was_open := _is_open
	var lasted := _now() - _began if was_open else 0.0
	for id: String in _there:
		_tell("left", {"id": id})
	_there.clear()
	_waiting.clear()
	_line = null
	_is_open = false
	if code == TAKEN_OVER:
		_not_before = _now() + LEAVE_IT
		_dial_at = _not_before
		_sought = _dial_at
	elif lasted >= STEADY:
		_dial_at = _now() + AGAIN
		_sought = _dial_at
	elif not was_open and _now() - _sought < ASK_UNTIL - ASK_LATER:  # It may only have been too many calls: Godot doesn't tell why a line was refused.
		_dial_at = _now() + ASK_LATER
	else:
		_give_up("The line broke.", code)


func _keep_alive() -> void:
	if _unanswered and _now() - _pinged > PONG:
		_line.close(-1)
		_broke(-1)
	elif not _unanswered and _now() - _pinged > PING:
		_ping()


func _ping() -> void:
	_pinged = _now()
	_unanswered = true
	_line.send_text("ping")


func _hear_all() -> void:
	while _line and _line.get_available_packet_count() > 0:
		var packet := _line.get_packet()
		_unanswered = false
		if _line.was_string_packet():
			_hear(packet.get_string_from_utf8())


func _hear(text: String) -> void:
	var json := JSON.new()
	if text == "pong" or json.parse(text) != OK or not json.data is Dictionary:
		return
	var e: Dictionary = json.data
	match e.get("e"):
		"joined" when _is_id(e.get("id")) and (_there.has(e.id) or _there.size() < MOST_PEOPLE):
			if _there.is_empty():  # As Apple does: not before somebody is there. Until then we are still looking.
				_tell("match", {"players": 1})
			_looking = false
			_there[e.id] = str(e.get("name", "")).left(LONGEST_NAME)
			_tell("joined", {"id": e.id, "name": _there[e.id]})
		"left" when _is_id(e.get("id")):
			if _there.erase(e.id):
				_tell("left", {"id": e.id})
		"heard" when _is_id(e.get("from")) and e.get("text") is String:
			if _there.has(e.from):
				_tell("heard", {"from": e.from, "text": e.text})
		"full":
			_give_up("The room is full.", 0)


static func _is_id(it: Variant) -> bool:
	return it is String and it.length() == 24 and it.is_valid_hex_number()


func _say(to: String, sure: bool, text: String) -> void:
	if not _is_open or _there.is_empty() or to != "" and not _there.has(to):
		return
	if text.to_utf8_buffer().size() > MOST_TO_SAY:
		_tell("failed", {"why": "It is too long.", "domain": "ours", "code": 0})
		return
	var said := JSON.stringify({"to": to, "text": text})
	if sure:
		_waiting.append(said)
		_send_waiting()
		if _waiting.size() > MOST_WAITING:
			_line.close()
			_broke(-1)
		return
	_count()
	if _waiting.is_empty() and _may >= FOR_SURE_ONES and _line.get_current_outbound_buffered_amount() < LATE_ANYWAY:
		_may -= 1.0
		_line.send_text(said)


## In the order in which it was said, and no faster than the server allows.
func _send_waiting() -> void:
	_count()
	while not _waiting.is_empty() and _may >= 1.0:
		if _line.get_current_outbound_buffered_amount() + _waiting[0].to_utf8_buffer().size() > BUFFER / 2:
			return
		if _line.send_text(_waiting[0]) != OK:
			return
		_waiting.pop_front()
		_may -= 1.0


func _count() -> void:
	_may = minf(_may + (_now() - _counted) * per_second, AT_ONCE)
	_counted = _now()


func _step_closing() -> void:
	for each: Array in _closing.duplicate():
		each[0].poll()
		if each[0].get_ready_state() == WebSocketPeer.STATE_CLOSED or _now() > each[1]:
			_closing.erase(each)
